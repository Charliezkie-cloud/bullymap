using System.Linq.Expressions;
using backend.Data;
using backend.DTOs.UserFavorites;
using backend.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services.UserFavorites
{
  public class UserFavoriteService
  {
    private const int NameMaxLength = 100;
    private const int AddressMaxLength = 255;
    private const int MapboxIdMaxLength = 255;
    private const int CoordinateScale = 6;

    private static readonly Expression<Func<UserFavorite, UserFavoriteResponseDto>> ResponseProjection =
      favorite => new UserFavoriteResponseDto
      {
        UserPublicId = favorite.User.PublicId,
        PlacePublicId = favorite.Place == null ? null : favorite.Place.PublicId,
        MapboxId = favorite.MapboxId,
        CreatedAt = favorite.CreatedAt,
        UpdatedAt = favorite.UpdatedAt,
        DeletedAt = favorite.DeletedAt,
        PlaceName = favorite.Place == null ? favorite.Name! : favorite.Place.Name,
        PlaceAddress = favorite.Place == null ? favorite.Address : favorite.Place.Address,
        PlaceLatitude = favorite.Place == null ? favorite.Latitude!.Value : favorite.Place.Latitude,
        PlaceLongitude = favorite.Place == null ? favorite.Longitude!.Value : favorite.Place.Longitude,
        PlacePhone = favorite.Place == null ? null : favorite.Place.Phone,
        PlaceEmail = favorite.Place == null ? null : favorite.Place.Email,
        CategoryCode = favorite.Place == null ? null : favorite.Place.Category.Code,
        OwnerUserId = favorite.Place == null ? null :
          favorite.Place.Owner == null ? null : favorite.Place.Owner.PublicId
      };

    private readonly ApplicationDbContext _dbContext;

    public UserFavoriteService(ApplicationDbContext dbContext)
    {
      _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<UserFavoriteResponseDto>> GetAsync(
      Guid requesterPublicId,
      bool isAdmin,
      bool includeDeleted,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.UserFavorites
        .AsNoTracking()
        .Where(favorite => favorite.Place == null || favorite.Place.DeletedAt == null);
      if (!isAdmin)
      {
        query = query.Where(favorite => favorite.User.PublicId == requesterPublicId);
      }

      if (!includeDeleted)
      {
        query = query.Where(favorite => favorite.DeletedAt == null);
      }

      var favorites = await query
        .OrderByDescending(favorite => favorite.CreatedAt)
        .ThenBy(favorite => favorite.Place == null ? Guid.Empty : favorite.Place.PublicId)
        .ThenBy(favorite => favorite.MapboxId)
        .ThenBy(favorite => favorite.User.PublicId)
        .Select(ResponseProjection)
        .ToListAsync(cancellationToken);

      foreach (var favorite in favorites)
      {
        NormalizeTimestamps(favorite);
      }

      return favorites;
    }

    public async Task<UserFavoriteResponseDto?> GetByKeysAsync(
      Guid userPublicId,
      Guid placePublicId,
      Guid requesterPublicId,
      bool isAdmin,
      bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return null;
      }

      var query = _dbContext.UserFavorites
        .AsNoTracking()
        .Where(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.Place != null &&
            favorite.Place.PublicId == placePublicId &&
            favorite.Place.DeletedAt == null);
      if (!includeDeleted)
      {
        query = query.Where(favorite => favorite.DeletedAt == null);
      }

      var favorite = await query
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);
      if (favorite is not null)
      {
        NormalizeTimestamps(favorite);
      }

      return favorite;
    }

    public async Task<UserFavoriteResponseDto?> GetByMapboxAsync(
      Guid userPublicId,
      string mapboxId,
      Guid requesterPublicId,
      bool isAdmin,
      bool includeDeleted,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return null;
      }

      var key = NormalizeMapboxKey(mapboxId);
      if (key.Length == 0)
      {
        return null;
      }

      var query = _dbContext.UserFavorites
        .AsNoTracking()
        .Where(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.MapboxId == key &&
            favorite.Place == null);
      if (!includeDeleted)
      {
        query = query.Where(favorite => favorite.DeletedAt == null);
      }

      var favorite = await query
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);
      if (favorite is not null)
      {
        NormalizeTimestamps(favorite);
      }

      return favorite;
    }

    public async Task<UserFavoriteResult> CreateAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CreateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return UserFavoriteResult.Unauthorized();
      }

      var targetUser = caller;
      if (request.UserPublicId is not null && request.UserPublicId != caller.PublicId)
      {
        if (!isAdmin)
        {
          return UserFavoriteResult.Forbidden();
        }

        var target = await FindActiveUserAsync(
          request.UserPublicId.Value,
          cancellationToken);
        if (target is null)
        {
          var userErrors = new Dictionary<string, string[]>
          {
            ["userPublicId"] = ["User was not found."]
          };
          return UserFavoriteResult.Validation(userErrors);
        }

        targetUser = target;
      }

      var hasPlace = request.PlacePublicId is not null;
      var hasMapboxLocation = request.MapboxId is not null;
      if (hasPlace && hasMapboxLocation)
      {
        var sourceErrors = new Dictionary<string, string[]>
        {
          ["mapboxId"] = ["Provide either placePublicId or a Mapbox location, not both."]
        };
        return UserFavoriteResult.Validation(sourceErrors);
      }

      if (!hasPlace && !hasMapboxLocation)
      {
        var sourceErrors = new Dictionary<string, string[]>
        {
          ["placePublicId"] = ["A place or Mapbox location is required."]
        };
        return UserFavoriteResult.Validation(sourceErrors);
      }

      if (hasPlace)
      {
        return await CreateForPlaceAsync(
          targetUser,
          request.PlacePublicId!.Value,
          cancellationToken);
      }

      var errors = new Dictionary<string, string[]>();
      var location = NormalizeMapboxLocation(
        request.MapboxId,
        request.PlaceName,
        request.PlaceAddress,
        request.PlaceLatitude,
        request.PlaceLongitude,
        errors);
      if (location is null)
      {
        return UserFavoriteResult.Validation(errors);
      }

      return await CreateForMapboxAsync(targetUser, location, cancellationToken);
    }

    public async Task<UserFavoriteResult> UpdateAsync(
      Guid userPublicId,
      Guid placePublicId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      if (request.IsDeleted is null)
      {
        var errors = new Dictionary<string, string[]>
        {
          ["isDeleted"] = ["Deletion state is required."]
        };
        return UserFavoriteResult.Validation(errors);
      }

      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return UserFavoriteResult.NotFound();
      }

      var favorite = await _dbContext.UserFavorites
        .Include(favorite => favorite.User)
        .Include(favorite => favorite.Place!)
          .ThenInclude(place => place!.Category)
        .Include(favorite => favorite.Place!)
          .ThenInclude(place => place!.Owner)
        .FirstOrDefaultAsync(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.Place != null &&
            favorite.Place.PublicId == placePublicId &&
            favorite.Place.DeletedAt == null,
          cancellationToken);
      if (favorite is null)
      {
        return UserFavoriteResult.NotFound();
      }

      var now = GetUtcNow();
      if (request.IsDeleted.Value)
      {
        favorite.DeletedAt ??= now;
      }
      else
      {
        favorite.DeletedAt = null;
      }

      favorite.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success(
        ToResponse(favorite, favorite.User.PublicId, favorite.Place));
    }

    public async Task<UserFavoriteResult> UpdateByMapboxAsync(
      Guid userPublicId,
      string mapboxId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdateUserFavoriteRequestDto request,
      CancellationToken cancellationToken)
    {
      if (request.IsDeleted is null)
      {
        var errors = new Dictionary<string, string[]>
        {
          ["isDeleted"] = ["Deletion state is required."]
        };
        return UserFavoriteResult.Validation(errors);
      }

      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return UserFavoriteResult.NotFound();
      }

      var key = NormalizeMapboxKey(mapboxId);
      if (key.Length == 0)
      {
        return UserFavoriteResult.NotFound();
      }

      var favorite = await _dbContext.UserFavorites
        .Include(favorite => favorite.User)
        .FirstOrDefaultAsync(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.MapboxId == key &&
            favorite.Place == null,
          cancellationToken);
      if (favorite is null)
      {
        return UserFavoriteResult.NotFound();
      }

      var now = GetUtcNow();
      if (request.IsDeleted.Value)
      {
        favorite.DeletedAt ??= now;
      }
      else
      {
        favorite.DeletedAt = null;
      }

      favorite.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success(
        ToResponse(favorite, favorite.User.PublicId, null));
    }

    public async Task<UserFavoriteResult> DeleteAsync(
      Guid userPublicId,
      Guid placePublicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return UserFavoriteResult.NotFound();
      }

      var favorite = await _dbContext.UserFavorites
        .FirstOrDefaultAsync(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.Place != null &&
            favorite.Place.PublicId == placePublicId &&
            favorite.DeletedAt == null,
          cancellationToken);
      if (favorite is null)
      {
        return UserFavoriteResult.NotFound();
      }

      var now = GetUtcNow();
      favorite.DeletedAt = now;
      favorite.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success();
    }

    public async Task<UserFavoriteResult> DeleteByMapboxAsync(
      Guid userPublicId,
      string mapboxId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return UserFavoriteResult.NotFound();
      }

      var key = NormalizeMapboxKey(mapboxId);
      if (key.Length == 0)
      {
        return UserFavoriteResult.NotFound();
      }

      var favorite = await _dbContext.UserFavorites
        .FirstOrDefaultAsync(
          favorite => favorite.User.PublicId == userPublicId &&
            favorite.MapboxId == key &&
            favorite.Place == null &&
            favorite.DeletedAt == null,
          cancellationToken);
      if (favorite is null)
      {
        return UserFavoriteResult.NotFound();
      }

      var now = GetUtcNow();
      favorite.DeletedAt = now;
      favorite.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success();
    }

    public async Task<UserFavoriteResult> ClearAsync(
      Guid requesterPublicId,
      CancellationToken cancellationToken)
    {
      var user = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (user is null)
      {
        return UserFavoriteResult.Unauthorized();
      }

      var favorites = await _dbContext.UserFavorites
        .Where(favorite => favorite.UserId == user.Id && favorite.DeletedAt == null)
        .ToListAsync(cancellationToken);
      if (favorites.Count == 0)
      {
        return UserFavoriteResult.Success();
      }

      var now = GetUtcNow();
      foreach (var favorite in favorites)
      {
        favorite.DeletedAt = now;
        favorite.UpdatedAt = now;
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success();
    }

    private async Task<UserFavoriteResult> CreateForPlaceAsync(
      User targetUser,
      Guid placePublicId,
      CancellationToken cancellationToken)
    {
      var place = await _dbContext.Places
        .AsNoTracking()
        .Include(place => place.Category)
        .Include(place => place.Owner)
        .FirstOrDefaultAsync(
          place => place.PublicId == placePublicId && place.DeletedAt == null,
          cancellationToken);
      if (place is null)
      {
        var placeErrors = new Dictionary<string, string[]>
        {
          ["placePublicId"] = ["Place was not found."]
        };
        return UserFavoriteResult.Validation(placeErrors);
      }

      var favorite = await _dbContext.UserFavorites
        .FirstOrDefaultAsync(
          favorite => favorite.UserId == targetUser.Id && favorite.PlaceId == place.Id,
          cancellationToken);
      var now = GetUtcNow();
      var isNew = false;
      if (favorite is null)
      {
        favorite = new UserFavorite
        {
          UserId = targetUser.Id,
          PlaceId = place.Id,
          CreatedAt = now,
          UpdatedAt = now
        };
        _dbContext.UserFavorites.Add(favorite);
        isNew = true;
      }
      else if (favorite.DeletedAt is not null)
      {
        favorite.CreatedAt = now;
        favorite.UpdatedAt = now;
        favorite.DeletedAt = null;
        isNew = true;
      }
      else
      {
        return UserFavoriteResult.Success(
          ToResponse(favorite, targetUser.PublicId, place));
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return UserFavoriteResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success(
        ToResponse(favorite, targetUser.PublicId, place),
        isNew);
    }

    private async Task<UserFavoriteResult> CreateForMapboxAsync(
      User targetUser,
      MapboxLocation location,
      CancellationToken cancellationToken)
    {
      var favorite = await _dbContext.UserFavorites
        .FirstOrDefaultAsync(
          favorite => favorite.UserId == targetUser.Id && favorite.MapboxId == location.MapboxId,
          cancellationToken);
      var now = GetUtcNow();
      var isNew = false;
      var shouldSave = false;
      if (favorite is null)
      {
        favorite = new UserFavorite
        {
          UserId = targetUser.Id,
          MapboxId = location.MapboxId,
          Name = location.Name,
          Address = location.Address,
          Latitude = location.Latitude,
          Longitude = location.Longitude,
          CreatedAt = now,
          UpdatedAt = now
        };
        _dbContext.UserFavorites.Add(favorite);
        isNew = true;
        shouldSave = true;
      }
      else if (favorite.DeletedAt is not null)
      {
        favorite.CreatedAt = now;
        favorite.UpdatedAt = now;
        favorite.DeletedAt = null;
        ApplyMapboxLocation(favorite, location);
        isNew = true;
        shouldSave = true;
      }
      else if (HasMapboxSnapshotChanged(favorite, location))
      {
        ApplyMapboxLocation(favorite, location);
        favorite.UpdatedAt = now;
        shouldSave = true;
      }

      if (!shouldSave)
      {
        return UserFavoriteResult.Success(
          ToResponse(favorite, targetUser.PublicId, null));
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return UserFavoriteResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        return UserFavoriteResult.ConcurrencyConflict();
      }

      return UserFavoriteResult.Success(
        ToResponse(favorite, targetUser.PublicId, null),
        isNew);
    }

    private async Task<User?> FindActiveUserAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      return await _dbContext.Users
        .AsNoTracking()
        .FirstOrDefaultAsync(
          user => user.PublicId == publicId && user.DeletedAt == null,
          cancellationToken);
    }

    private static MapboxLocation? NormalizeMapboxLocation(
      string? rawMapboxId,
      string? rawName,
      string? rawAddress,
      decimal? rawLatitude,
      decimal? rawLongitude,
      IDictionary<string, string[]> errors)
    {
      var mapboxId = rawMapboxId?.Trim() ?? string.Empty;
      if (string.IsNullOrEmpty(mapboxId))
      {
        errors["mapboxId"] = ["Mapbox ID is required."];
      }
      else if (mapboxId.Length > MapboxIdMaxLength)
      {
        errors["mapboxId"] = [$"Mapbox ID must be at most {MapboxIdMaxLength} characters."];
      }

      var name = rawName?.Trim() ?? string.Empty;
      if (string.IsNullOrEmpty(name))
      {
        errors["placeName"] = ["Name is required."];
      }
      else if (name.Length > NameMaxLength)
      {
        errors["placeName"] = [$"Name must be at most {NameMaxLength} characters."];
      }

      var address = NormalizeOptionalText(
        rawAddress,
        "placeAddress",
        "Address",
        AddressMaxLength,
        errors);
      var latitude = NormalizeCoordinate(
        rawLatitude,
        "placeLatitude",
        "Latitude",
        -90m,
        90m,
        errors);
      var longitude = NormalizeCoordinate(
        rawLongitude,
        "placeLongitude",
        "Longitude",
        -180m,
        180m,
        errors);
      if (errors.Count > 0 || latitude is null || longitude is null)
      {
        return null;
      }

      return new MapboxLocation(
        mapboxId,
        name,
        address,
        latitude.Value,
        longitude.Value);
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

    private static string NormalizeMapboxKey(string mapboxId)
    {
      return mapboxId.Trim();
    }

    private static bool HasMapboxSnapshotChanged(
      UserFavorite favorite,
      MapboxLocation location)
    {
      return !string.Equals(favorite.Name, location.Name, StringComparison.Ordinal) ||
        !string.Equals(favorite.Address, location.Address, StringComparison.Ordinal) ||
        favorite.Latitude != location.Latitude ||
        favorite.Longitude != location.Longitude;
    }

    private static void ApplyMapboxLocation(
      UserFavorite favorite,
      MapboxLocation location)
    {
      favorite.MapboxId = location.MapboxId;
      favorite.Name = location.Name;
      favorite.Address = location.Address;
      favorite.Latitude = location.Latitude;
      favorite.Longitude = location.Longitude;
    }

    private static UserFavoriteResponseDto ToResponse(
      UserFavorite favorite,
      Guid userPublicId,
      Place? place)
    {
      return new UserFavoriteResponseDto
      {
        UserPublicId = userPublicId,
        PlacePublicId = place?.PublicId,
        MapboxId = favorite.MapboxId,
        CreatedAt = NormalizeTimestamp(favorite.CreatedAt),
        UpdatedAt = NormalizeTimestamp(favorite.UpdatedAt),
        DeletedAt = NormalizeTimestamp(favorite.DeletedAt),
        PlaceName = place?.Name ?? favorite.Name ?? string.Empty,
        PlaceAddress = place?.Address ?? favorite.Address,
        PlaceLatitude = place?.Latitude ?? favorite.Latitude ?? 0m,
        PlaceLongitude = place?.Longitude ?? favorite.Longitude ?? 0m,
        PlacePhone = place?.Phone,
        PlaceEmail = place?.Email,
        CategoryCode = place?.Category.Code,
        OwnerUserId = place?.Owner?.PublicId
      };
    }

    private static void NormalizeTimestamps(UserFavoriteResponseDto favorite)
    {
      favorite.CreatedAt = NormalizeTimestamp(favorite.CreatedAt);
      favorite.UpdatedAt = NormalizeTimestamp(favorite.UpdatedAt);
      favorite.DeletedAt = NormalizeTimestamp(favorite.DeletedAt);
    }

    private static DateTime GetUtcNow()
    {
      return TruncateToMilliseconds(DateTime.UtcNow);
    }

    private static DateTime TruncateToMilliseconds(DateTime value)
    {
      var ticks = value.Ticks - value.Ticks % TimeSpan.TicksPerMillisecond;
      return new DateTime(ticks, value.Kind);
    }

    private static DateTime NormalizeTimestamp(DateTime value)
    {
      return DateTime.SpecifyKind(value, DateTimeKind.Utc);
    }

    private static DateTime? NormalizeTimestamp(DateTime? value)
    {
      if (value is null)
      {
        return null;
      }

      return NormalizeTimestamp(value.Value);
    }

    private static bool IsForeignKeyViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 547 };
    }

    private static bool IsUniqueViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 2601 or 2627 };
    }

    private sealed record MapboxLocation(
      string MapboxId,
      string Name,
      string? Address,
      decimal Latitude,
      decimal Longitude);
  }
}
