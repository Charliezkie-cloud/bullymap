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
    private static readonly Expression<Func<UserFavorite, UserFavoriteResponseDto>> ResponseProjection =
      favorite => new UserFavoriteResponseDto
      {
        UserPublicId = favorite.User.PublicId,
        PlacePublicId = favorite.Place.PublicId,
        CreatedAt = favorite.CreatedAt,
        UpdatedAt = favorite.UpdatedAt,
        DeletedAt = favorite.DeletedAt,
        PlaceName = favorite.Place.Name,
        PlaceAddress = favorite.Place.Address,
        PlaceLatitude = favorite.Place.Latitude,
        PlaceLongitude = favorite.Place.Longitude,
        PlacePhone = favorite.Place.Phone,
        PlaceEmail = favorite.Place.Email,
        CategoryCode = favorite.Place.Category.Code,
        OwnerUserId = favorite.Place.Owner == null ? null : favorite.Place.Owner.PublicId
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
        .Where(favorite => favorite.Place.DeletedAt == null);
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
        .ThenBy(favorite => favorite.Place.PublicId)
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

      if (request.PlacePublicId is null)
      {
        var placeErrors = new Dictionary<string, string[]>
        {
          ["placePublicId"] = ["Place is required."]
        };
        return UserFavoriteResult.Validation(placeErrors);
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
        .Include(favorite => favorite.Place)
          .ThenInclude(place => place.Category)
        .Include(favorite => favorite.Place)
          .ThenInclude(place => place.Owner)
        .FirstOrDefaultAsync(
          favorite => favorite.User.PublicId == userPublicId &&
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

    private static UserFavoriteResponseDto ToResponse(
      UserFavorite favorite,
      Guid userPublicId,
      Place place)
    {
      return new UserFavoriteResponseDto
      {
        UserPublicId = userPublicId,
        PlacePublicId = place.PublicId,
        CreatedAt = NormalizeTimestamp(favorite.CreatedAt),
        UpdatedAt = NormalizeTimestamp(favorite.UpdatedAt),
        DeletedAt = NormalizeTimestamp(favorite.DeletedAt),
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
  }
}
