using System.Linq.Expressions;
using System.Text.RegularExpressions;
using backend.Data;
using backend.DTOs.Places;
using backend.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services
{
  public class PlaceService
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

    private static readonly Expression<Func<Place, PlaceResponseDto>> ResponseProjection =
      place => new PlaceResponseDto
      {
        PublicId = place.PublicId,
        OwnerUserId = place.Owner == null ? null : place.Owner.PublicId,
        CategoryCode = place.Category.Code,
        Name = place.Name,
        Latitude = place.Latitude,
        Longitude = place.Longitude,
        Address = place.Address,
        Phone = place.Phone,
        Email = place.Email,
        CreatedAt = place.CreatedAt,
        UpdatedAt = place.UpdatedAt
      };

    private readonly ApplicationDbContext _dbContext;

    public PlaceService(ApplicationDbContext dbContext)
    {
      _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<PlaceResponseDto>> GetAsync(
      CancellationToken cancellationToken)
    {
      var places = await _dbContext.Places
        .AsNoTracking()
        .Where(place => place.DeletedAt == null)
        .OrderBy(place => place.Name)
        .ThenBy(place => place.PublicId)
        .Select(ResponseProjection)
        .ToListAsync(cancellationToken);

      foreach (var place in places)
      {
        NormalizeTimestamps(place);
      }

      return places;
    }

    public async Task<PlaceResponseDto?> GetByPublicIdAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      var place = await _dbContext.Places
        .AsNoTracking()
        .Where(place => place.PublicId == publicId && place.DeletedAt == null)
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);

      if (place is not null)
      {
        NormalizeTimestamps(place);
      }

      return place;
    }

    public async Task<PlaceResult> CreateAsync(
      CreatePlaceRequestDto request,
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
        return PlaceResult.Validation(errors);
      }

      var category = await _dbContext.Categories
        .AsNoTracking()
        .FirstOrDefaultAsync(
          category => category.Code == categoryCode,
          cancellationToken);
      if (category is null)
      {
        errors["categoryCode"] = ["Category was not found."];
        return PlaceResult.Validation(errors);
      }

      if (!category.IsActive)
      {
        errors["categoryCode"] = ["Category is inactive."];
        return PlaceResult.Validation(errors);
      }

      User? owner = null;
      if (request.OwnerUserId is not null)
      {
        owner = await FindActiveOwnerAsync(
          request.OwnerUserId.Value,
          cancellationToken);
        if (owner is null)
        {
          errors["ownerUserId"] = ["Owner user was not found."];
          return PlaceResult.Validation(errors);
        }
      }

      var now = DateTime.UtcNow;
      var place = new Place
      {
        PublicId = Guid.CreateVersion7(),
        OwnerUserId = owner?.Id,
        CategoryId = category.Id,
        Name = fields.Name,
        Latitude = fields.Latitude,
        Longitude = fields.Longitude,
        Address = fields.Address,
        Phone = fields.Phone,
        Email = fields.Email,
        CreatedAt = now,
        UpdatedAt = now
      };

      _dbContext.Places.Add(place);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return PlaceResult.ReferenceConflict();
      }

      return PlaceResult.Success(ToResponse(place, category.Code, owner?.PublicId));
    }

    public async Task<PlaceResult> UpdateAsync(
      Guid publicId,
      UpdatePlaceRequestDto request,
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
        return PlaceResult.Validation(errors);
      }

      var place = await _dbContext.Places
        .Include(place => place.Owner)
        .FirstOrDefaultAsync(
          place => place.PublicId == publicId && place.DeletedAt == null,
          cancellationToken);
      if (place is null)
      {
        return PlaceResult.NotFound();
      }

      var category = await _dbContext.Categories
        .AsNoTracking()
        .FirstOrDefaultAsync(
          category => category.Code == categoryCode,
          cancellationToken);
      if (category is null)
      {
        errors["categoryCode"] = ["Category was not found."];
        return PlaceResult.Validation(errors);
      }

      if (!category.IsActive && category.Id != place.CategoryId)
      {
        errors["categoryCode"] = ["Category is inactive."];
        return PlaceResult.Validation(errors);
      }

      var ownerPublicId = place.Owner?.PublicId;
      if (request.OwnerUserId is not null && request.OwnerUserId != ownerPublicId)
      {
        var owner = await FindActiveOwnerAsync(
          request.OwnerUserId.Value,
          cancellationToken);
        if (owner is null)
        {
          errors["ownerUserId"] = ["Owner user was not found."];
          return PlaceResult.Validation(errors);
        }

        place.OwnerUserId = owner.Id;
        ownerPublicId = owner.PublicId;
      }

      place.CategoryId = category.Id;
      place.Name = fields.Name;
      place.Latitude = fields.Latitude;
      place.Longitude = fields.Longitude;
      place.Address = fields.Address;
      place.Phone = fields.Phone;
      place.Email = fields.Email;
      place.UpdatedAt = DateTime.UtcNow;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return PlaceResult.ReferenceConflict();
      }

      return PlaceResult.Success(ToResponse(place, category.Code, ownerPublicId));
    }

    public async Task<PlaceResult> DeleteAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      var place = await _dbContext.Places.FirstOrDefaultAsync(
        place => place.PublicId == publicId && place.DeletedAt == null,
        cancellationToken);
      if (place is null)
      {
        return PlaceResult.NotFound();
      }

      var now = DateTime.UtcNow;
      place.DeletedAt = now;
      place.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return PlaceResult.ConcurrencyConflict();
      }

      return PlaceResult.Success();
    }

    private async Task<User?> FindActiveOwnerAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      return await _dbContext.Users
        .AsNoTracking()
        .FirstOrDefaultAsync(
          user => user.PublicId == publicId && user.DeletedAt == null,
          cancellationToken);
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

    private static PlaceResponseDto ToResponse(
      Place place,
      string categoryCode,
      Guid? ownerPublicId)
    {
      return new PlaceResponseDto
      {
        PublicId = place.PublicId,
        OwnerUserId = ownerPublicId,
        CategoryCode = categoryCode,
        Name = place.Name,
        Latitude = place.Latitude,
        Longitude = place.Longitude,
        Address = place.Address,
        Phone = place.Phone,
        Email = place.Email,
        CreatedAt = DateTime.SpecifyKind(place.CreatedAt, DateTimeKind.Utc),
        UpdatedAt = DateTime.SpecifyKind(place.UpdatedAt, DateTimeKind.Utc)
      };
    }

    private static void NormalizeTimestamps(PlaceResponseDto place)
    {
      place.CreatedAt = DateTime.SpecifyKind(place.CreatedAt, DateTimeKind.Utc);
      place.UpdatedAt = DateTime.SpecifyKind(place.UpdatedAt, DateTimeKind.Utc);
    }

    private static bool IsForeignKeyViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 547 };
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
