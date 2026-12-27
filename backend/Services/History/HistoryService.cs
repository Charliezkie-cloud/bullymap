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
    private static readonly Expression<Func<UserHistory, HistoryResponseDto>> ResponseProjection =
      history => new HistoryResponseDto
      {
        UserPublicId = history.User.PublicId,
        PlacePublicId = history.Place.PublicId,
        FirstViewedAt = history.FirstViewedAt,
        LastViewedAt = history.LastViewedAt,
        ViewCount = history.ViewCount,
        UpdatedAt = history.UpdatedAt,
        DeletedAt = history.DeletedAt,
        PlaceName = history.Place.Name,
        PlaceAddress = history.Place.Address,
        PlaceLatitude = history.Place.Latitude,
        PlaceLongitude = history.Place.Longitude,
        PlacePhone = history.Place.Phone,
        PlaceEmail = history.Place.Email,
        CategoryCode = history.Place.Category.Code,
        OwnerUserId = history.Place.Owner == null ? null : history.Place.Owner.PublicId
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
        .Where(history => history.Place.DeletedAt == null);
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
        .ThenBy(history => history.Place.PublicId)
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

      if (request.PlacePublicId is null)
      {
        var placeErrors = new Dictionary<string, string[]>
        {
          ["placePublicId"] = ["Place is required."]
        };
        return HistoryResult.Validation(placeErrors);
      }

      var place = await _dbContext.Places
        .AsNoTracking()
        .Include(place => place.Category)
        .Include(place => place.Owner)
        .FirstOrDefaultAsync(
          place => place.PublicId == request.PlacePublicId.Value && place.DeletedAt == null,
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
        .Include(history => history.Place)
          .ThenInclude(place => place.Category)
        .Include(history => history.Place)
          .ThenInclude(place => place.Owner)
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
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

    public async Task<HistoryResult> DeleteAsync(
      Guid userPublicId,
      Guid placePublicId,
      CancellationToken cancellationToken)
    {
      var history = await _dbContext.UserHistories
        .FirstOrDefaultAsync(
          history => history.User.PublicId == userPublicId &&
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

    private static HistoryResponseDto ToResponse(
      UserHistory history,
      Guid userPublicId,
      Place place)
    {
      return new HistoryResponseDto
      {
        UserPublicId = userPublicId,
        PlacePublicId = place.PublicId,
        FirstViewedAt = NormalizeTimestamp(history.FirstViewedAt),
        LastViewedAt = NormalizeTimestamp(history.LastViewedAt),
        ViewCount = history.ViewCount,
        UpdatedAt = NormalizeTimestamp(history.UpdatedAt),
        DeletedAt = NormalizeTimestamp(history.DeletedAt),
        PlaceName = place.Name,
        PlaceAddress = place.Address,
        PlaceLatitude = place.Latitude,
        PlaceLongitude = place.Longitude,
        PlacePhone = place.Phone,
        PlaceEmail = place.Email,
        CategoryCode = place.Category.Code,
        OwnerUserId = place.Owner?.PublicId
      };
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
  }
}
