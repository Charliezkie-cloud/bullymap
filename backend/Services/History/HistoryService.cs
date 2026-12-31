using System.Linq.Expressions;
using backend.Data;
using backend.DTOs.History;
using backend.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services.History
{
  public class HistoryService
  {
    private const int NameMaxLength = 100;
    private const int AddressMaxLength = 255;
    private const int MapboxIdMaxLength = 255;
    private const int CoordinateScale = 6;

    private static readonly Expression<Func<UserHistory, HistoryResponseDto>> ResponseProjection =
      history => new HistoryResponseDto
      {
        UserPublicId = history.User.PublicId,
        PlacePublicId = history.Place == null ? null : history.Place.PublicId,
        MapboxId = history.MapboxId,
        FirstViewedAt = history.FirstViewedAt,
        LastViewedAt = history.LastViewedAt,
        ViewCount = history.ViewCount,
        UpdatedAt = history.UpdatedAt,
        DeletedAt = history.DeletedAt,
        PlaceName = history.Place == null ? history.Name! : history.Place.Name,
        PlaceAddress = history.Place == null ? history.Address : history.Place.Address,
        PlaceLatitude = history.Place == null ? history.Latitude!.Value : history.Place.Latitude,
        PlaceLongitude = history.Place == null ? history.Longitude!.Value : history.Place.Longitude,
        PlacePhone = history.Place == null ? null : history.Place.Phone,
        PlaceEmail = history.Place == null ? null : history.Place.Email,
        CategoryCode = history.Place == null ? null : history.Place.Category.Code,
        OwnerUserId = history.Place == null ? null :
          history.Place.Owner == null ? null : history.Place.Owner.PublicId
      };

    private readonly ApplicationDbContext _dbContext;

    public HistoryService(ApplicationDbContext dbContext)
    {
      _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<HistoryResponseDto>> GetAsync(
      Guid requesterPublicId,
      bool isAdmin,
      bool includeDeleted,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.UserHistories
        .AsNoTracking()
        .Where(history => history.Place == null || history.Place.DeletedAt == null);
      if (!isAdmin)
      {
        query = query.Where(history => history.User.PublicId == requesterPublicId);
      }

      if (!includeDeleted)
      {
        query = query.Where(history => history.DeletedAt == null);
      }

      var histories = await query
        .OrderByDescending(history => history.LastViewedAt)
        .ThenBy(history => history.Place == null ? Guid.Empty : history.Place.PublicId)
        .ThenBy(history => history.MapboxId)
        .ThenBy(history => history.User.PublicId)
        .Select(ResponseProjection)
        .ToListAsync(cancellationToken);

      foreach (var history in histories)
      {
        NormalizeTimestamps(history);
      }

      return histories;
    }

    public async Task<HistoryResponseDto?> GetByKeysAsync(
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

      var query = _dbContext.UserHistories
        .AsNoTracking()
        .Where(
          history => history.User.PublicId == userPublicId &&
            history.Place != null &&
            history.Place.PublicId == placePublicId &&
            history.Place.DeletedAt == null);
      if (!includeDeleted)
      {
        query = query.Where(history => history.DeletedAt == null);
      }

      var history = await query
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);
      if (history is not null)
      {
        NormalizeTimestamps(history);
      }

      return history;
    }

    public async Task<HistoryResponseDto?> GetByMapboxAsync(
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

      var query = _dbContext.UserHistories
        .AsNoTracking()
        .Where(
          history => history.User.PublicId == userPublicId &&
            history.MapboxId == key &&
            history.Place == null);
      if (!includeDeleted)
      {
        query = query.Where(history => history.DeletedAt == null);
      }

      var history = await query
        .Select(ResponseProjection)
        .FirstOrDefaultAsync(cancellationToken);
      if (history is not null)
      {
        NormalizeTimestamps(history);
      }

      return history;
    }

    public async Task<HistoryResult> RecordAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CreateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return HistoryResult.Unauthorized();
      }

      var targetUser = caller;
      if (request.UserPublicId is not null && request.UserPublicId != caller.PublicId)
      {
        if (!isAdmin)
        {
          return HistoryResult.Forbidden();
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
          return HistoryResult.Validation(userErrors);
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
        return HistoryResult.Validation(sourceErrors);
      }

      if (!hasPlace && !hasMapboxLocation)
      {
        var sourceErrors = new Dictionary<string, string[]>
        {
          ["placePublicId"] = ["A place or Mapbox location is required."]
        };
        return HistoryResult.Validation(sourceErrors);
      }

      if (hasPlace)
      {
        return await RecordForPlaceAsync(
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
        return HistoryResult.Validation(errors);
      }

      return await RecordForMapboxAsync(targetUser, location, cancellationToken);
    }

    public async Task<HistoryResult> UpdateAsync(
      Guid userPublicId,
      Guid placePublicId,
      UpdateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var firstViewedAt = NormalizeRequestTimestamp(
        request.FirstViewedAt,
        "firstViewedAt",
        "First viewed time",
        errors);
      var lastViewedAt = NormalizeRequestTimestamp(
        request.LastViewedAt,
        "lastViewedAt",
        "Last viewed time",
        errors);
      var viewCount = NormalizeViewCount(request.ViewCount, errors);
      if (firstViewedAt is not null &&
        lastViewedAt is not null &&
        firstViewedAt > lastViewedAt)
      {
        errors["lastViewedAt"] = ["Last viewed time must be on or after first viewed time."];
      }

      if (errors.Count > 0 ||
        firstViewedAt is null ||
        lastViewedAt is null ||
        viewCount is null)
      {
        return HistoryResult.Validation(errors);
      }

      var history = await _dbContext.UserHistories
        .Include(history => history.User)
        .Include(history => history.Place!)
          .ThenInclude(place => place!.Category)
        .Include(history => history.Place!)
          .ThenInclude(place => place!.Owner)
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
            history.Place != null &&
            history.Place.PublicId == placePublicId &&
            history.Place.DeletedAt == null,
          cancellationToken);
      if (history is null)
      {
        return HistoryResult.NotFound();
      }

      var now = GetUtcNow();
      history.FirstViewedAt = firstViewedAt.Value;
      history.LastViewedAt = lastViewedAt.Value;
      history.ViewCount = viewCount.Value;
      if (request.IsDeleted.HasValue)
      {
        if (request.IsDeleted.Value)
        {
          history.DeletedAt ??= now;
        }
        else
        {
          history.DeletedAt = null;
        }
      }

      history.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return HistoryResult.ReferenceConflict();
      }

      return HistoryResult.Success(
        ToResponse(history, history.User.PublicId, history.Place));
    }

    public async Task<HistoryResult> UpdateByMapboxAsync(
      Guid userPublicId,
      string mapboxId,
      UpdateHistoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var firstViewedAt = NormalizeRequestTimestamp(
        request.FirstViewedAt,
        "firstViewedAt",
        "First viewed time",
        errors);
      var lastViewedAt = NormalizeRequestTimestamp(
        request.LastViewedAt,
        "lastViewedAt",
        "Last viewed time",
        errors);
      var viewCount = NormalizeViewCount(request.ViewCount, errors);
      if (firstViewedAt is not null &&
        lastViewedAt is not null &&
        firstViewedAt > lastViewedAt)
      {
        errors["lastViewedAt"] = ["Last viewed time must be on or after first viewed time."];
      }

      if (errors.Count > 0 ||
        firstViewedAt is null ||
        lastViewedAt is null ||
        viewCount is null)
      {
        return HistoryResult.Validation(errors);
      }

      var key = NormalizeMapboxKey(mapboxId);
      if (key.Length == 0)
      {
        return HistoryResult.NotFound();
      }

      var history = await _dbContext.UserHistories
        .Include(history => history.User)
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
            history.MapboxId == key &&
            history.Place == null,
          cancellationToken);
      if (history is null)
      {
        return HistoryResult.NotFound();
      }

      var now = GetUtcNow();
      history.FirstViewedAt = firstViewedAt.Value;
      history.LastViewedAt = lastViewedAt.Value;
      history.ViewCount = viewCount.Value;
      if (request.IsDeleted.HasValue)
      {
        if (request.IsDeleted.Value)
        {
          history.DeletedAt ??= now;
        }
        else
        {
          history.DeletedAt = null;
        }
      }

      history.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return HistoryResult.ReferenceConflict();
      }

      return HistoryResult.Success(
        ToResponse(history, history.User.PublicId, null));
    }

    public async Task<HistoryResult> DeleteAsync(
      Guid userPublicId,
      Guid placePublicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return HistoryResult.NotFound();
      }

      var history = await _dbContext.UserHistories
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
            history.Place != null &&
            history.Place.PublicId == placePublicId &&
            history.DeletedAt == null,
          cancellationToken);
      if (history is null)
      {
        return HistoryResult.NotFound();
      }

      var now = GetUtcNow();
      history.DeletedAt = now;
      history.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }

      return HistoryResult.Success();
    }

    public async Task<HistoryResult> DeleteByMapboxAsync(
      Guid userPublicId,
      string mapboxId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return HistoryResult.NotFound();
      }

      var key = NormalizeMapboxKey(mapboxId);
      if (key.Length == 0)
      {
        return HistoryResult.NotFound();
      }

      var history = await _dbContext.UserHistories
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
            history.MapboxId == key &&
            history.Place == null &&
            history.DeletedAt == null,
          cancellationToken);
      if (history is null)
      {
        return HistoryResult.NotFound();
      }

      var now = GetUtcNow();
      history.DeletedAt = now;
      history.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }

      return HistoryResult.Success();
    }

    public async Task<HistoryResult> ClearAsync(
      Guid requesterPublicId,
      CancellationToken cancellationToken)
    {
      var user = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (user is null)
      {
        return HistoryResult.Unauthorized();
      }

      var histories = await _dbContext.UserHistories
        .Where(history => history.UserId == user.Id && history.DeletedAt == null)
        .ToListAsync(cancellationToken);
      if (histories.Count == 0)
      {
        return HistoryResult.Success();
      }

      var now = GetUtcNow();
      foreach (var history in histories)
      {
        history.DeletedAt = now;
        history.UpdatedAt = now;
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }

      return HistoryResult.Success();
    }

    private async Task<HistoryResult> RecordForPlaceAsync(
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
        return HistoryResult.Validation(placeErrors);
      }

      var history = await _dbContext.UserHistories
        .FirstOrDefaultAsync(
          history => history.UserId == targetUser.Id && history.PlaceId == place.Id,
          cancellationToken);
      var now = GetUtcNow();
      var isNew = false;
      if (history is null)
      {
        history = new UserHistory
        {
          UserId = targetUser.Id,
          PlaceId = place.Id,
          FirstViewedAt = now,
          LastViewedAt = now,
          ViewCount = 1,
          UpdatedAt = now
        };
        _dbContext.UserHistories.Add(history);
        isNew = true;
      }
      else if (history.DeletedAt is not null)
      {
        history.FirstViewedAt = now;
        history.LastViewedAt = now;
        history.ViewCount = 1;
        history.DeletedAt = null;
        history.UpdatedAt = now;
        isNew = true;
      }
      else
      {
        history.LastViewedAt = now;
        history.ViewCount++;
        history.UpdatedAt = now;
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return HistoryResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        return HistoryResult.ConcurrencyConflict();
      }

      return HistoryResult.Success(
        ToResponse(history, targetUser.PublicId, place),
        isNew);
    }

    private async Task<HistoryResult> RecordForMapboxAsync(
      User targetUser,
      MapboxLocation location,
      CancellationToken cancellationToken)
    {
      var history = await _dbContext.UserHistories
        .FirstOrDefaultAsync(
          history => history.UserId == targetUser.Id && history.MapboxId == location.MapboxId,
          cancellationToken);
      var now = GetUtcNow();
      var isNew = false;
      if (history is null)
      {
        history = new UserHistory
        {
          UserId = targetUser.Id,
          MapboxId = location.MapboxId,
          Name = location.Name,
          Address = location.Address,
          Latitude = location.Latitude,
          Longitude = location.Longitude,
          FirstViewedAt = now,
          LastViewedAt = now,
          ViewCount = 1,
          UpdatedAt = now
        };
        _dbContext.UserHistories.Add(history);
        isNew = true;
      }
      else if (history.DeletedAt is not null)
      {
        history.FirstViewedAt = now;
        history.LastViewedAt = now;
        history.ViewCount = 1;
        history.DeletedAt = null;
        ApplyMapboxLocation(history, location);
        history.UpdatedAt = now;
        isNew = true;
      }
      else
      {
        history.LastViewedAt = now;
        history.ViewCount++;
        ApplyMapboxLocation(history, location);
        history.UpdatedAt = now;
      }

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return HistoryResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return HistoryResult.ReferenceConflict();
      }
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        return HistoryResult.ConcurrencyConflict();
      }

      return HistoryResult.Success(
        ToResponse(history, targetUser.PublicId, null),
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

    private static void ApplyMapboxLocation(
      UserHistory history,
      MapboxLocation location)
    {
      history.MapboxId = location.MapboxId;
      history.Name = location.Name;
      history.Address = location.Address;
      history.Latitude = location.Latitude;
      history.Longitude = location.Longitude;
    }

    private static HistoryResponseDto ToResponse(
      UserHistory history,
      Guid userPublicId,
      Place? place)
    {
      return new HistoryResponseDto
      {
        UserPublicId = userPublicId,
        PlacePublicId = place?.PublicId,
        MapboxId = history.MapboxId,
        FirstViewedAt = NormalizeTimestamp(history.FirstViewedAt),
        LastViewedAt = NormalizeTimestamp(history.LastViewedAt),
        ViewCount = history.ViewCount,
        UpdatedAt = NormalizeTimestamp(history.UpdatedAt),
        DeletedAt = NormalizeTimestamp(history.DeletedAt),
        PlaceName = place?.Name ?? history.Name ?? string.Empty,
        PlaceAddress = place?.Address ?? history.Address,
        PlaceLatitude = place?.Latitude ?? history.Latitude ?? 0m,
        PlaceLongitude = place?.Longitude ?? history.Longitude ?? 0m,
        PlacePhone = place?.Phone,
        PlaceEmail = place?.Email,
        CategoryCode = place?.Category.Code,
        OwnerUserId = place?.Owner?.PublicId
      };
    }

    private static DateTime? NormalizeRequestTimestamp(
      DateTime? rawValue,
      string field,
      string label,
      IDictionary<string, string[]> errors)
    {
      if (rawValue is null)
      {
        errors[field] = [$"{label} is required."];
        return null;
      }

      var value = rawValue.Value;
      if (value == DateTime.MinValue)
      {
        errors[field] = [$"{label} must be a valid timestamp."];
        return null;
      }

      var utcValue = value.Kind switch
      {
        DateTimeKind.Utc => value,
        DateTimeKind.Local => value.ToUniversalTime(),
        _ => DateTime.SpecifyKind(value, DateTimeKind.Utc)
      };

      return TruncateToMilliseconds(utcValue);
    }

    private static int? NormalizeViewCount(
      int? rawValue,
      IDictionary<string, string[]> errors)
    {
      if (rawValue is null)
      {
        errors["viewCount"] = ["View count is required."];
        return null;
      }

      if (rawValue < 1)
      {
        errors["viewCount"] = ["View count must be at least 1."];
        return null;
      }

      return rawValue;
    }

    private static void NormalizeTimestamps(HistoryResponseDto history)
    {
      history.FirstViewedAt = NormalizeTimestamp(history.FirstViewedAt);
      history.LastViewedAt = NormalizeTimestamp(history.LastViewedAt);
      history.UpdatedAt = NormalizeTimestamp(history.UpdatedAt);
      history.DeletedAt = NormalizeTimestamp(history.DeletedAt);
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
