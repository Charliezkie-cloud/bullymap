using System.Linq.Expressions;
using System.Text.RegularExpressions;
using backend.Data;
using backend.DTOs.PlaceSubmissions;
using backend.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services
{
  public class PlaceSubmissionService
  {
    private const int CategoryCodeMaxLength = 50;
    private const int NameMaxLength = 100;
    private const int AddressMaxLength = 255;
    private const int PhoneMaxLength = 20;
    private const int EmailMaxLength = 254;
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

    public PlaceSubmissionService(ApplicationDbContext dbContext)
    {
      _dbContext = dbContext;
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
      }

      return submission;
    }

    public async Task<PlaceSubmissionResult> CreateAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CreatePlaceSubmissionRequestDto request,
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

      var now = DateTime.UtcNow;
      var placeSubmission = new PlaceSubmission
      {
        PublicId = Guid.CreateVersion7(),
        PlaceId = targetPlace?.Id,
        SubmittedByUserId = submitter.Id,
        CategoryId = category.Id,
        Name = fields.Name,
        Latitude = fields.Latitude,
        Longitude = fields.Longitude,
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
        return PlaceSubmissionResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsPendingSubmissionConflict(exception))
      {
        return PlaceSubmissionResult.PendingSubmissionExists();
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

      placeSubmission.CategoryId = category.Id;
      placeSubmission.Name = fields.Name;
      placeSubmission.Latitude = fields.Latitude;
      placeSubmission.Longitude = fields.Longitude;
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
        return PlaceSubmissionResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return PlaceSubmissionResult.ReferenceConflict();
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

      _dbContext.PlaceSubmissions.Remove(placeSubmission);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceSubmissionResult.ConcurrencyConflict();
      }

      return PlaceSubmissionResult.Success();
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

    private static PlaceSubmissionResponseDto ToResponse(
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
