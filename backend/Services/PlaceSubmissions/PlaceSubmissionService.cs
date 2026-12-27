using System.Linq.Expressions;
using System.Text.RegularExpressions;
using backend.Data;
using backend.DTOs.PlaceSubmissions;
using backend.Models;
using backend.Services.ImageStorage;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace backend.Services.PlaceSubmissions
{
  public class PlaceSubmissionService
  {
    private const int CategoryCodeMaxLength = 50;
    private const int NameMaxLength = 100;
    private const int AddressMaxLength = 255;
    private const int PhoneMaxLength = 20;
    private const int EmailMaxLength = 254;
    private const int RejectionReasonMaxLength = 1000;
    private const int CoordinateScale = 6;

    private static readonly Regex PhonePattern = new(
      @"\A\+[1-9][0-9]{1,14}\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex EmailPattern = new(
      @"\A[A-Za-z0-9_%+\-]+(?:\.[A-Za-z0-9_%+\-]+)*@(?:[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}\z",
      RegexOptions.CultureInvariant);

    private static readonly Expression<Func<PlaceSubmission, PlaceSubmissionResponseDto>> ResponseProjection =
      submission => new PlaceSubmissionResponseDto
      {
        PublicId = submission.PublicId,
        PlacePublicId = submission.Place == null ? null : submission.Place.PublicId,
        SubmittedByUserId = submission.SubmittedByUser.PublicId,
        CategoryCode = submission.Category.Code,
        Name = submission.Name,
        Latitude = submission.Latitude,
        Longitude = submission.Longitude,
        LogoKey = submission.LogoKey,
        Address = submission.Address,
        Phone = submission.Phone,
        Email = submission.Email,
        Status = submission.Status == PlaceSubmissionStatus.Pending
          ? "PENDING"
          : submission.Status == PlaceSubmissionStatus.Approved ? "APPROVED" : "REJECTED",
        ReviewedByUserId = submission.ReviewedByUser == null ? null : submission.ReviewedByUser.PublicId,
        ReviewedAt = submission.ReviewedAt,
        RejectionReason = submission.RejectionReason,
        CreatedAt = submission.CreatedAt,
        UpdatedAt = submission.UpdatedAt
      };

    private readonly ApplicationDbContext _dbContext;
    private readonly IImageStorage _imageStorage;
    private readonly LogoImageProcessor _imageProcessor;
    private readonly ILogger<PlaceSubmissionService> _logger;

    public PlaceSubmissionService(
      ApplicationDbContext dbContext,
      IImageStorage imageStorage,
      LogoImageProcessor imageProcessor,
      ILogger<PlaceSubmissionService> logger)
    {
      _dbContext = dbContext;
      _imageStorage = imageStorage;
      _imageProcessor = imageProcessor;
      _logger = logger;
    }

    public async Task<IReadOnlyList<PlaceSubmissionResponseDto>> GetAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.PlaceSubmissions.AsNoTracking();
      if (!isAdmin)
      {
        query = query.Where(
          submission => submission.SubmittedByUser.PublicId == requesterPublicId);
      }

      var submissions = await query
        .OrderByDescending(submission => submission.CreatedAt)
        .ThenByDescending(submission => submission.PublicId)
        .Select(ResponseProjection)
        .ToListAsync(cancellationToken);

      foreach (var submission in submissions)
      {
        NormalizeTimestamps(submission);
        ResolveLogoUrl(submission);
      }

      return submissions;
    }

    public async Task<PlaceSubmissionResponseDto?> GetByPublicIdAsync(
      Guid publicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      var submission = await _dbContext.PlaceSubmissions
        .AsNoTracking()
        .Where(
          submission => submission.PublicId == publicId &&
            (isAdmin || submission.SubmittedByUser.PublicId == requesterPublicId))
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);

      if (submission is not null)
      {
        NormalizeTimestamps(submission);
        ResolveLogoUrl(submission);
      }

      return submission;
    }

    public async Task<PlaceSubmissionResult> CreateAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CreatePlaceSubmissionRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var submitter = await _dbContext.Users
        .AsNoTracking()
        .FirstOrDefaultAsync(
          user => user.PublicId == requesterPublicId && user.DeletedAt == null,
          cancellationToken);
      if (submitter is null)
      {
        return PlaceSubmissionResult.Unauthorized();
      }

      var errors = new Dictionary<string, string[]>();
      var categoryCode = NormalizeCategoryCode(request.CategoryCode, errors);
      var fields = NormalizeFields(
        request.Name,
        request.Latitude,
        request.Longitude,
        request.Address,
        request.Phone,
        request.Email,
        errors);
      if (categoryCode is null || fields is null)
      {
        return PlaceSubmissionResult.Validation(errors);
      }

      var category = await _dbContext.Categories
        .AsNoTracking()
        .FirstOrDefaultAsync(
          category => category.Code == categoryCode,
          cancellationToken);
      if (category is null)
      {
        errors["categoryCode"] = ["Category was not found."];
        return PlaceSubmissionResult.Validation(errors);
      }

      if (!category.IsActive)
      {
        errors["categoryCode"] = ["Category is inactive."];
        return PlaceSubmissionResult.Validation(errors);
      }

      Place? targetPlace = null;
      if (request.PlacePublicId is not null)
      {
        targetPlace = await _dbContext.Places
          .AsNoTracking()
          .FirstOrDefaultAsync(
            place => place.PublicId == request.PlacePublicId.Value && place.DeletedAt == null,
            cancellationToken);
        if (targetPlace is null)
        {
          errors["placePublicId"] = ["Place was not found."];
          return PlaceSubmissionResult.Validation(errors);
        }

        if (!isAdmin && targetPlace.OwnerUserId != submitter.Id)
        {
          return PlaceSubmissionResult.Forbidden();
        }
      }

      if (targetPlace is not null)
      {
        var hasPendingSubmission = await _dbContext.PlaceSubmissions.AnyAsync(
          submission => submission.PlaceId == targetPlace.Id &&
            submission.Status == PlaceSubmissionStatus.Pending,
          cancellationToken);
        if (hasPendingSubmission)
        {
          return PlaceSubmissionResult.PendingSubmissionExists();
        }
      }

      string? logoKey = null;
      if (logoContent is not null)
      {
        var logoUpload = await UploadLogoAsync(logoContent, cancellationToken);
        if (logoUpload.Errors is not null)
        {
          return PlaceSubmissionResult.Validation(logoUpload.Errors);
        }

        if (logoUpload.StorageUnavailable)
        {
          return PlaceSubmissionResult.StorageUnavailable();
        }

        logoKey = logoUpload.Key;
      }

      var now = DateTime.UtcNow;
      var placeSubmission = new PlaceSubmission
      {
        PublicId = Guid.CreateVersion7(),
        PlaceId = targetPlace?.Id,
        IsNewListing = targetPlace is null,
        SubmittedByUserId = submitter.Id,
        CategoryId = category.Id,
        Name = fields.Name,
        Latitude = fields.Latitude,
        Longitude = fields.Longitude,
        LogoKey = logoKey,
        Address = fields.Address,
        Phone = fields.Phone,
        Email = fields.Email,
        Status = PlaceSubmissionStatus.Pending,
        CreatedAt = now,
        UpdatedAt = now
      };

      _dbContext.PlaceSubmissions.Add(placeSubmission);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        await DeleteUploadedLogoAsync(logoKey);
        return PlaceSubmissionResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsPendingSubmissionConflict(exception))
      {
        await DeleteUploadedLogoAsync(logoKey);
        return PlaceSubmissionResult.PendingSubmissionExists();
      }
      catch
      {
        await DeleteUploadedLogoAsync(logoKey);
        throw;
      }

      return PlaceSubmissionResult.Success(ToResponse(
        placeSubmission,
        categoryCode,
        submitter.PublicId,
        null,
        targetPlace?.PublicId));
    }

    public async Task<PlaceSubmissionResult> UpdateAsync(
      Guid publicId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdatePlaceSubmissionRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var categoryCode = NormalizeCategoryCode(request.CategoryCode, errors);
      var fields = NormalizeFields(
        request.Name,
        request.Latitude,
        request.Longitude,
        request.Address,
        request.Phone,
        request.Email,
        errors);
      if (categoryCode is null || fields is null)
      {
        return PlaceSubmissionResult.Validation(errors);
      }

      var query = _dbContext.PlaceSubmissions
        .Include(submission => submission.SubmittedByUser)
        .Include(submission => submission.ReviewedByUser)
        .Include(submission => submission.Place)
        .Where(submission => submission.PublicId == publicId);
      if (!isAdmin)
      {
        query = query.Where(
          submission => submission.SubmittedByUser.PublicId == requesterPublicId);
      }

      var placeSubmission = await query.FirstOrDefaultAsync(cancellationToken);
      if (placeSubmission is null)
      {
        return PlaceSubmissionResult.NotFound();
      }

      if (!isAdmin && placeSubmission.Status != PlaceSubmissionStatus.Pending)
      {
        return PlaceSubmissionResult.NotPending();
      }

      var category = await _dbContext.Categories
        .AsNoTracking()
        .FirstOrDefaultAsync(
          category => category.Code == categoryCode,
          cancellationToken);
      if (category is null)
      {
        errors["categoryCode"] = ["Category was not found."];
        return PlaceSubmissionResult.Validation(errors);
      }

      if (!category.IsActive && category.Id != placeSubmission.CategoryId)
      {
        errors["categoryCode"] = ["Category is inactive."];
        return PlaceSubmissionResult.Validation(errors);
      }

      string? newLogoKey = null;
      if (logoContent is not null)
      {
        var logoUpload = await UploadLogoAsync(logoContent, cancellationToken);
        if (logoUpload.Errors is not null)
        {
          return PlaceSubmissionResult.Validation(logoUpload.Errors);
        }

        if (logoUpload.StorageUnavailable)
        {
          return PlaceSubmissionResult.StorageUnavailable();
        }

        newLogoKey = logoUpload.Key;
      }

      var oldLogoKey = placeSubmission.LogoKey;
      placeSubmission.CategoryId = category.Id;
      placeSubmission.Name = fields.Name;
      placeSubmission.Latitude = fields.Latitude;
      placeSubmission.Longitude = fields.Longitude;
      if (newLogoKey is not null)
      {
        placeSubmission.LogoKey = newLogoKey;
      }

      placeSubmission.Address = fields.Address;
      placeSubmission.Phone = fields.Phone;
      placeSubmission.Email = fields.Email;
      placeSubmission.UpdatedAt = DateTime.UtcNow;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        await DeleteUploadedLogoAsync(newLogoKey);
        return PlaceSubmissionResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        await DeleteUploadedLogoAsync(newLogoKey);
        return PlaceSubmissionResult.ReferenceConflict();
      }
      catch
      {
        await DeleteUploadedLogoAsync(newLogoKey);
        throw;
      }

      if (!string.Equals(oldLogoKey, placeSubmission.LogoKey, StringComparison.Ordinal))
      {
        await DeleteUnreferencedLogoAsync(oldLogoKey);
      }

      return PlaceSubmissionResult.Success(ToResponse(
        placeSubmission,
        categoryCode,
        placeSubmission.SubmittedByUser.PublicId,
        placeSubmission.ReviewedByUser?.PublicId,
        placeSubmission.Place?.PublicId));
    }

    public async Task<PlaceSubmissionResult> DeleteAsync(
      Guid publicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.PlaceSubmissions
        .Where(submission => submission.PublicId == publicId);
      if (!isAdmin)
      {
        query = query.Where(
          submission => submission.SubmittedByUser.PublicId == requesterPublicId);
      }

      var placeSubmission = await query.FirstOrDefaultAsync(cancellationToken);
      if (placeSubmission is null)
      {
        return PlaceSubmissionResult.NotFound();
      }

      var logoKey = placeSubmission.LogoKey;
      _dbContext.PlaceSubmissions.Remove(placeSubmission);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceSubmissionResult.ConcurrencyConflict();
      }

      await DeleteUnreferencedLogoAsync(logoKey);
      return PlaceSubmissionResult.Success();
    }

    public async Task<PlaceSubmissionResult> RemoveLogoAsync(
      Guid publicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.PlaceSubmissions
        .Where(submission => submission.PublicId == publicId);
      if (!isAdmin)
      {
        query = query.Where(
          submission => submission.SubmittedByUser.PublicId == requesterPublicId);
      }

      var placeSubmission = await query.FirstOrDefaultAsync(cancellationToken);
      if (placeSubmission is null)
      {
        return PlaceSubmissionResult.NotFound();
      }

      if (!isAdmin && placeSubmission.Status != PlaceSubmissionStatus.Pending)
      {
        return PlaceSubmissionResult.NotPending();
      }

      if (string.IsNullOrEmpty(placeSubmission.LogoKey))
      {
        return PlaceSubmissionResult.Success();
      }

      var logoKey = placeSubmission.LogoKey;
      placeSubmission.LogoKey = null;
      placeSubmission.UpdatedAt = DateTime.UtcNow;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceSubmissionResult.ConcurrencyConflict();
      }

      await DeleteUnreferencedLogoAsync(logoKey);
      return PlaceSubmissionResult.Success();
    }

    public async Task<PlaceSubmissionResult> ApproveAsync(
      Guid publicId,
      Guid reviewerPublicId,
      CancellationToken cancellationToken)
    {
      var reviewer = await FindActiveReviewerAsync(reviewerPublicId, cancellationToken);
      if (reviewer is null)
      {
        return PlaceSubmissionResult.Unauthorized();
      }

      var placeSubmission = await FindSubmissionForReviewAsync(publicId, cancellationToken);
      if (placeSubmission is null)
      {
        return PlaceSubmissionResult.NotFound();
      }

      if (placeSubmission.Status is not (PlaceSubmissionStatus.Pending or PlaceSubmissionStatus.Rejected))
      {
        return PlaceSubmissionResult.NotPending();
      }

      var isNewListing = placeSubmission.IsNewListing;
      var place = placeSubmission.Place;
      if (isNewListing)
      {
        if (!placeSubmission.Category.IsActive)
        {
          return PlaceSubmissionResult.CategoryInactive();
        }

        if (placeSubmission.PlaceId is not null && place is null)
        {
          return PlaceSubmissionResult.TargetPlaceUnavailable();
        }
      }
      else
      {
        if (place is null || place.DeletedAt is not null)
        {
          return PlaceSubmissionResult.TargetPlaceUnavailable();
        }

        if (!placeSubmission.Category.IsActive && placeSubmission.CategoryId != place.CategoryId)
        {
          return PlaceSubmissionResult.CategoryInactive();
        }
      }

      string? newPlaceLogoKey = null;
      if (!string.IsNullOrEmpty(placeSubmission.LogoKey))
      {
        try
        {
          newPlaceLogoKey = await _imageStorage.CopyAsync(
            placeSubmission.LogoKey,
            cancellationToken);
        }
        catch (ImageStorageException exception)
        {
          _logger.LogWarning(exception, "A submitted logo could not be copied for approval.");
          return PlaceSubmissionResult.StorageUnavailable();
        }
      }

      var oldPlaceLogoKey = place?.LogoKey;
      var now = DateTime.UtcNow;
      Place targetPlace;
      if (isNewListing && place is null)
      {
        targetPlace = new Place
        {
          PublicId = Guid.CreateVersion7(),
          OwnerUserId = placeSubmission.SubmittedByUserId,
          CategoryId = placeSubmission.CategoryId,
          Name = placeSubmission.Name,
          Latitude = placeSubmission.Latitude,
          Longitude = placeSubmission.Longitude,
          LogoKey = newPlaceLogoKey,
          Address = placeSubmission.Address,
          Phone = placeSubmission.Phone,
          Email = placeSubmission.Email,
          CreatedAt = now,
          UpdatedAt = now
        };
        _dbContext.Places.Add(targetPlace);
        placeSubmission.Place = targetPlace;
      }
      else
      {
        targetPlace = place!;
        if (isNewListing)
        {
          targetPlace.DeletedAt = null;
        }

        targetPlace.CategoryId = placeSubmission.CategoryId;
        targetPlace.Name = placeSubmission.Name;
        targetPlace.Latitude = placeSubmission.Latitude;
        targetPlace.Longitude = placeSubmission.Longitude;
        if (isNewListing || newPlaceLogoKey is not null)
        {
          targetPlace.LogoKey = newPlaceLogoKey;
        }

        targetPlace.Address = placeSubmission.Address;
        targetPlace.Phone = placeSubmission.Phone;
        targetPlace.Email = placeSubmission.Email;
        targetPlace.UpdatedAt = now;
      }

      placeSubmission.Status = PlaceSubmissionStatus.Approved;
      placeSubmission.ReviewedByUserId = reviewer.Id;
      placeSubmission.ReviewedAt = now;
      placeSubmission.RejectionReason = null;
      placeSubmission.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        await DeleteUploadedLogoAsync(newPlaceLogoKey);
        return PlaceSubmissionResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        await DeleteUploadedLogoAsync(newPlaceLogoKey);
        return PlaceSubmissionResult.ReferenceConflict();
      }
      catch
      {
        await DeleteUploadedLogoAsync(newPlaceLogoKey);
        throw;
      }

      if (!string.Equals(oldPlaceLogoKey, targetPlace.LogoKey, StringComparison.Ordinal))
      {
        await DeleteUnreferencedLogoAsync(oldPlaceLogoKey);
      }

      return PlaceSubmissionResult.Success(ToResponse(
        placeSubmission,
        placeSubmission.Category.Code,
        placeSubmission.SubmittedByUser.PublicId,
        reviewer.PublicId,
        targetPlace.PublicId));
    }

    public async Task<PlaceSubmissionResult> RejectAsync(
      Guid publicId,
      Guid reviewerPublicId,
      RejectPlaceSubmissionRequestDto request,
      CancellationToken cancellationToken)
    {
      var reviewer = await FindActiveReviewerAsync(reviewerPublicId, cancellationToken);
      if (reviewer is null)
      {
        return PlaceSubmissionResult.Unauthorized();
      }

      var errors = new Dictionary<string, string[]>();
      var rejectionReason = NormalizeRejectionReason(request.RejectionReason, errors);
      if (rejectionReason is null)
      {
        return PlaceSubmissionResult.Validation(errors);
      }

      var placeSubmission = await FindSubmissionForReviewAsync(publicId, cancellationToken);
      if (placeSubmission is null)
      {
        return PlaceSubmissionResult.NotFound();
      }

      if (placeSubmission.Status is not (PlaceSubmissionStatus.Pending or PlaceSubmissionStatus.Approved))
      {
        return PlaceSubmissionResult.NotPending();
      }

      var now = DateTime.UtcNow;
      if (placeSubmission.Status == PlaceSubmissionStatus.Approved)
      {
        if (!placeSubmission.IsNewListing)
        {
          return PlaceSubmissionResult.NotReversible();
        }

        var place = placeSubmission.Place;
        if (place is not null && place.DeletedAt is null)
        {
          place.DeletedAt = now;
          place.UpdatedAt = now;
        }
      }

      placeSubmission.Status = PlaceSubmissionStatus.Rejected;
      placeSubmission.ReviewedByUserId = reviewer.Id;
      placeSubmission.ReviewedAt = now;
      placeSubmission.RejectionReason = rejectionReason;
      placeSubmission.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceSubmissionResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return PlaceSubmissionResult.ReferenceConflict();
      }

      return PlaceSubmissionResult.Success(ToResponse(
        placeSubmission,
        placeSubmission.Category.Code,
        placeSubmission.SubmittedByUser.PublicId,
        reviewer.PublicId,
        placeSubmission.Place?.PublicId));
    }

    private async Task<User?> FindActiveReviewerAsync(
      Guid reviewerPublicId,
      CancellationToken cancellationToken)
    {
      return await _dbContext.Users
        .AsNoTracking()
        .FirstOrDefaultAsync(
          user => user.PublicId == reviewerPublicId && user.DeletedAt == null,
          cancellationToken);
    }

    private async Task<PlaceSubmission?> FindSubmissionForReviewAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      return await _dbContext.PlaceSubmissions
        .Include(submission => submission.SubmittedByUser)
        .Include(submission => submission.Category)
        .Include(submission => submission.Place)
        .FirstOrDefaultAsync(
          submission => submission.PublicId == publicId,
          cancellationToken);
    }

    private async Task<LogoUploadOutcome> UploadLogoAsync(
      Stream content,
      CancellationToken cancellationToken)
    {
      var processed = await _imageProcessor.ProcessAsync(content, cancellationToken);
      if (!processed.IsSuccess)
      {
        var logoErrors = new Dictionary<string, string[]>
        {
          ["file"] = [processed.Error ?? "Logo image is not valid."]
        };
        return new LogoUploadOutcome(null, logoErrors, false);
      }

      try
      {
        using var sanitized = new MemoryStream(processed.Content!, writable: false);
        var key = await _imageStorage.UploadAsync(
          sanitized,
          processed.Extension!,
          processed.ContentType!,
          cancellationToken);
        return new LogoUploadOutcome(key, null, false);
      }
      catch (ImageStorageException exception)
      {
        _logger.LogWarning(exception, "A logo image could not be uploaded.");
        return new LogoUploadOutcome(null, null, true);
      }
    }

    private async Task DeleteUploadedLogoAsync(string? logoKey)
    {
      if (string.IsNullOrEmpty(logoKey))
      {
        return;
      }

      try
      {
        await _imageStorage.DeleteAsync(logoKey, CancellationToken.None);
      }
      catch (Exception exception)
      {
        _logger.LogWarning(
          exception,
          "A newly uploaded logo image could not be deleted after a failed save: {LogoKey}.",
          logoKey);
      }
    }

    private async Task DeleteUnreferencedLogoAsync(string? logoKey)
    {
      if (string.IsNullOrEmpty(logoKey))
      {
        return;
      }

      try
      {
        var isReferenced = await _dbContext.Places
            .AsNoTracking()
            .AnyAsync(place => place.LogoKey == logoKey, CancellationToken.None) ||
          await _dbContext.PlaceSubmissions
            .AsNoTracking()
            .AnyAsync(submission => submission.LogoKey == logoKey, CancellationToken.None);
        if (isReferenced)
        {
          return;
        }

        await _imageStorage.DeleteAsync(logoKey, CancellationToken.None);
      }
      catch (Exception exception)
      {
        _logger.LogWarning(
          exception,
          "A replaced or removed logo image could not be cleaned up: {LogoKey}.",
          logoKey);
      }
    }

    private static string? NormalizeRejectionReason(
      string? rawReason,
      IDictionary<string, string[]> errors)
    {
      var reason = rawReason?.Trim() ?? string.Empty;
      if (string.IsNullOrEmpty(reason))
      {
        errors["rejectionReason"] = ["Rejection reason is required."];
        return null;
      }

      if (reason.Length > RejectionReasonMaxLength)
      {
        errors["rejectionReason"] = [$"Rejection reason must be at most {RejectionReasonMaxLength} characters."];
        return null;
      }

      return reason;
    }

    private static string? NormalizeCategoryCode(
      string? rawCode,
      IDictionary<string, string[]> errors)
    {
      var code = rawCode?.Trim() ?? string.Empty;
      if (string.IsNullOrEmpty(code))
      {
        errors["categoryCode"] = ["Category code is required."];
        return null;
      }

      if (code.Length > CategoryCodeMaxLength)
      {
        errors["categoryCode"] = [$"Category code must be at most {CategoryCodeMaxLength} characters."];
        return null;
      }

      return code;
    }

    private static PlaceFields? NormalizeFields(
      string? rawName,
      decimal? rawLatitude,
      decimal? rawLongitude,
      string? rawAddress,
      string? rawPhone,
      string? rawEmail,
      Dictionary<string, string[]> errors)
    {
      var name = rawName?.Trim() ?? string.Empty;
      if (string.IsNullOrWhiteSpace(name))
      {
        errors["name"] = ["Name is required."];
      }
      else if (name.Length > NameMaxLength)
      {
        errors["name"] = [$"Name must be at most {NameMaxLength} characters."];
      }

      var latitude = NormalizeCoordinate(
        rawLatitude,
        "latitude",
        "Latitude",
        -90m,
        90m,
        errors);
      var longitude = NormalizeCoordinate(
        rawLongitude,
        "longitude",
        "Longitude",
        -180m,
        180m,
        errors);
      var address = NormalizeOptionalText(
        rawAddress,
        "address",
        "Address",
        AddressMaxLength,
        errors);
      var phone = NormalizePhone(rawPhone, errors);
      var email = NormalizeEmail(rawEmail, errors);

      if (errors.Count > 0 || latitude is null || longitude is null)
      {
        return null;
      }

      return new PlaceFields(
        name,
        latitude.Value,
        longitude.Value,
        address,
        phone,
        email);
    }

    private static decimal? NormalizeCoordinate(
      decimal? rawValue,
      string field,
      string label,
      decimal minimum,
      decimal maximum,
      IDictionary<string, string[]> errors)
    {
      if (rawValue is null)
      {
        errors[field] = [$"{label} is required."];
        return null;
      }

      var value = rawValue.Value;
      if (value < minimum || value > maximum)
      {
        errors[field] = [$"{label} must be between {minimum} and {maximum}."];
        return null;
      }

      if (decimal.Round(value, CoordinateScale) != value)
      {
        errors[field] = [$"{label} must have at most {CoordinateScale} decimal places."];
        return null;
      }

      return value;
    }

    private static string? NormalizeOptionalText(
      string? rawValue,
      string field,
      string label,
      int maxLength,
      IDictionary<string, string[]> errors)
    {
      var value = rawValue?.Trim();
      if (string.IsNullOrEmpty(value))
      {
        return null;
      }

      if (value.Length > maxLength)
      {
        errors[field] = [$"{label} must be at most {maxLength} characters."];
      }

      return value;
    }

    private static string? NormalizePhone(
      string? rawPhone,
      IDictionary<string, string[]> errors)
    {
      var phone = rawPhone?.Trim();
      if (string.IsNullOrEmpty(phone))
      {
        return null;
      }

      if (phone.Length > PhoneMaxLength)
      {
        errors["phone"] = [$"Phone must be at most {PhoneMaxLength} characters."];
        return phone;
      }

      if (!PhonePattern.IsMatch(phone))
      {
        errors["phone"] = ["Phone must be a valid E.164 number."];
      }

      return phone;
    }

    private static string? NormalizeEmail(
      string? rawEmail,
      IDictionary<string, string[]> errors)
    {
      var email = rawEmail?.Trim();
      if (string.IsNullOrEmpty(email))
      {
        return null;
      }

      if (email.Length > EmailMaxLength)
      {
        errors["email"] = [$"Email must be at most {EmailMaxLength} characters."];
        return email;
      }

      if (!EmailPattern.IsMatch(email))
      {
        errors["email"] = ["Email must be a valid email address."];
      }

      return email;
    }

    private PlaceSubmissionResponseDto ToResponse(
      PlaceSubmission submission,
      string categoryCode,
      Guid submittedByUserId,
      Guid? reviewedByUserId,
      Guid? placePublicId)
    {
      return new PlaceSubmissionResponseDto
      {
        PublicId = submission.PublicId,
        PlacePublicId = placePublicId,
        SubmittedByUserId = submittedByUserId,
        CategoryCode = categoryCode,
        Name = submission.Name,
        Latitude = submission.Latitude,
        Longitude = submission.Longitude,
        LogoUrl = GetLogoUrl(submission.LogoKey),
        Address = submission.Address,
        Phone = submission.Phone,
        Email = submission.Email,
        Status = submission.Status.ToString().ToUpperInvariant(),
        ReviewedByUserId = reviewedByUserId,
        ReviewedAt = NormalizeTimestamp(submission.ReviewedAt),
        RejectionReason = submission.RejectionReason,
        CreatedAt = DateTime.SpecifyKind(submission.CreatedAt, DateTimeKind.Utc),
        UpdatedAt = DateTime.SpecifyKind(submission.UpdatedAt, DateTimeKind.Utc)
      };
    }

    private static void NormalizeTimestamps(PlaceSubmissionResponseDto submission)
    {
      submission.CreatedAt = DateTime.SpecifyKind(submission.CreatedAt, DateTimeKind.Utc);
      submission.UpdatedAt = DateTime.SpecifyKind(submission.UpdatedAt, DateTimeKind.Utc);
      submission.ReviewedAt = NormalizeTimestamp(submission.ReviewedAt);
    }

    private void ResolveLogoUrl(PlaceSubmissionResponseDto submission)
    {
      submission.LogoUrl = GetLogoUrl(submission.LogoKey);
    }

    private string? GetLogoUrl(string? logoKey)
    {
      if (string.IsNullOrEmpty(logoKey))
      {
        return null;
      }

      return _imageStorage.GetUrl(logoKey);
    }

    private static DateTime? NormalizeTimestamp(DateTime? value)
    {
      if (value is null)
      {
        return null;
      }

      return DateTime.SpecifyKind(value.Value, DateTimeKind.Utc);
    }

    private static bool IsForeignKeyViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 547 };
    }

    private static bool IsPendingSubmissionConflict(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 2601 or 2627 } sqlException &&
        sqlException.Message.Contains(
          "UX_PlaceSubmissions_PendingPerPlace",
          StringComparison.Ordinal);
    }

    private sealed record LogoUploadOutcome(
      string? Key,
      IReadOnlyDictionary<string, string[]>? Errors,
      bool StorageUnavailable);

    private sealed class PlaceFields
    {
      public PlaceFields(
        string name,
        decimal latitude,
        decimal longitude,
        string? address,
        string? phone,
        string? email)
      {
        Name = name;
        Latitude = latitude;
        Longitude = longitude;
        Address = address;
        Phone = phone;
        Email = email;
      }

      public string Name { get; }
      public decimal Latitude { get; }
      public decimal Longitude { get; }
      public string? Address { get; }
      public string? Phone { get; }
      public string? Email { get; }
    }
  }
}
