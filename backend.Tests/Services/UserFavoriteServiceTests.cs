using backend.DTOs.UserFavorites;
using backend.Services.UserFavorites;
using backend.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace backend.Tests.Services
{
  public class UserFavoriteServiceTests
  {
    [Fact]
    public async Task CreateAsync_WithMapboxLocation_StoresSnapshot()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);
      var mapboxId = "mbx.favorite.one";

      var result = await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId, name: "Mapbox Cafe", address: " 1 Main Street "),
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.None, result.Failure);
      Assert.True(result.IsNew);
      var response = Assert.IsType<UserFavoriteResponseDto>(result.Favorite);
      Assert.Equal(user.PublicId, response.UserPublicId);
      Assert.Null(response.PlacePublicId);
      Assert.Equal(mapboxId, response.MapboxId);
      Assert.Equal("Mapbox Cafe", response.PlaceName);
      Assert.Equal("1 Main Street", response.PlaceAddress);
      Assert.Equal(10.315700m, response.PlaceLatitude);
      Assert.Equal(123.885400m, response.PlaceLongitude);
      Assert.Null(response.PlacePhone);
      Assert.Null(response.PlaceEmail);
      Assert.Null(response.CategoryCode);
      Assert.Null(response.OwnerUserId);

      var saved = await dbContext.UserFavorites.SingleAsync();
      Assert.Equal(user.Id, saved.UserId);
      Assert.Null(saved.PlaceId);
      Assert.Equal(mapboxId, saved.MapboxId);
      Assert.Equal("Mapbox Cafe", saved.Name);
      Assert.Equal("1 Main Street", saved.Address);
      Assert.Equal(10.315700m, saved.Latitude);
      Assert.Equal(123.885400m, saved.Longitude);
    }

    [Fact]
    public async Task CreateAsync_WithActiveMapboxLocation_RefreshesSnapshotAndPreservesCreatedAt()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);
      var mapboxId = "mbx.favorite.refresh";
      var originalCreatedAt = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);
      var originalUpdatedAt = originalCreatedAt.AddMinutes(1);

      var first = await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId, name: "Original Name", address: "Old Address"),
        CancellationToken.None);
      Assert.True(first.IsNew);
      var saved = await dbContext.UserFavorites.SingleAsync();
      saved.CreatedAt = originalCreatedAt;
      saved.UpdatedAt = originalUpdatedAt;
      await dbContext.SaveChangesAsync();

      var result = await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId, name: "Updated Name", address: null),
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.None, result.Failure);
      Assert.False(result.IsNew);
      var response = Assert.IsType<UserFavoriteResponseDto>(result.Favorite);
      Assert.Equal("Updated Name", response.PlaceName);
      Assert.Null(response.PlaceAddress);
      Assert.Equal(originalCreatedAt, response.CreatedAt);

      var updated = await dbContext.UserFavorites.AsNoTracking().SingleAsync();
      Assert.Equal(originalCreatedAt, updated.CreatedAt);
      Assert.True(updated.UpdatedAt > originalUpdatedAt);
      Assert.Equal("Updated Name", updated.Name);
      Assert.Null(updated.Address);
      Assert.Single(await dbContext.UserFavorites.ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WithCatalogPlace_ReturnsLivePlaceFields()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, ownerUserId: user.Id);
      place.Address = "Catalog Address";
      place.Phone = "+639171234567";
      place.Email = "catalog@example.com";
      await dbContext.SaveChangesAsync();
      var service = new UserFavoriteService(dbContext);

      var result = await service.CreateAsync(
        user.PublicId,
        false,
        new CreateUserFavoriteRequestDto { PlacePublicId = place.PublicId },
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.None, result.Failure);
      var response = Assert.IsType<UserFavoriteResponseDto>(result.Favorite);
      Assert.Equal(place.PublicId, response.PlacePublicId);
      Assert.Null(response.MapboxId);
      Assert.Equal(place.Name, response.PlaceName);
      Assert.Equal(place.Address, response.PlaceAddress);
      Assert.Equal(place.Latitude, response.PlaceLatitude);
      Assert.Equal(place.Longitude, response.PlaceLongitude);
      Assert.Equal(place.Phone, response.PlacePhone);
      Assert.Equal(place.Email, response.PlaceEmail);
      Assert.Equal(category.Code, response.CategoryCode);
      Assert.Equal(user.PublicId, response.OwnerUserId);
    }

    [Fact]
    public async Task CreateAsync_WithBothLocationSources_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);

      var result = await service.CreateAsync(
        user.PublicId,
        false,
        new CreateUserFavoriteRequestDto
        {
          PlacePublicId = Guid.NewGuid(),
          MapboxId = "mbx.favorite.both"
        },
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.Validation, result.Failure);
      Assert.Contains("mapboxId", result.Errors.Keys);
      Assert.Empty(await dbContext.UserFavorites.ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WithIncompleteMapboxLocation_ReturnsRequiredFieldErrors()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);

      var result = await service.CreateAsync(
        user.PublicId,
        false,
        new CreateUserFavoriteRequestDto
        {
          MapboxId = "mbx.favorite.incomplete",
          PlaceName = " ",
          PlaceLatitude = 91m
        },
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.Validation, result.Failure);
      Assert.Contains("placeName", result.Errors.Keys);
      Assert.Contains("placeLatitude", result.Errors.Keys);
      Assert.Contains("placeLongitude", result.Errors.Keys);
      Assert.Empty(await dbContext.UserFavorites.ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WithCaseDifferentMapboxIds_CreatesDistinctRows()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);

      var first = await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest("mbx.favorite.Case", name: "Upper"),
        CancellationToken.None);
      var second = await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest("mbx.favorite.case", name: "Lower"),
        CancellationToken.None);

      Assert.Equal(UserFavoriteFailure.None, first.Failure);
      Assert.Equal(UserFavoriteFailure.None, second.Failure);
      Assert.Equal(2, await dbContext.UserFavorites.CountAsync());
    }

    [Fact]
    public async Task GetAsync_WithMapboxFavoriteAndDeletedPlaceFavorite_ReturnsOnlyMapboxRow()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category);
      var service = new UserFavoriteService(dbContext);
      var mapboxId = "mbx.favorite.list";

      await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId),
        CancellationToken.None);
      await service.CreateAsync(
        user.PublicId,
        false,
        new CreateUserFavoriteRequestDto { PlacePublicId = place.PublicId },
        CancellationToken.None);
      place.DeletedAt = DateTime.UtcNow;
      await dbContext.SaveChangesAsync();

      var favorites = await service.GetAsync(
        user.PublicId,
        false,
        false,
        CancellationToken.None);

      var favorite = Assert.Single(favorites);
      Assert.Equal(mapboxId, favorite.MapboxId);
      Assert.Null(favorite.PlacePublicId);
      Assert.Equal("Mapbox Cafe", favorite.PlaceName);
    }

    [Fact]
    public async Task UpdateByMapboxAsync_TogglesTombstoneAndPreservesCreatedAt()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new UserFavoriteService(dbContext);
      var mapboxId = "mbx.favorite.update";
      var createdAt = new DateTime(2026, 2, 1, 0, 0, 0, DateTimeKind.Utc);

      await service.CreateAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId),
        CancellationToken.None);
      var saved = await dbContext.UserFavorites.SingleAsync();
      saved.CreatedAt = createdAt;
      await dbContext.SaveChangesAsync();

      var deleted = await service.UpdateByMapboxAsync(
        user.PublicId,
        mapboxId,
        user.PublicId,
        false,
        new UpdateUserFavoriteRequestDto { IsDeleted = true },
        CancellationToken.None);
      Assert.Equal(UserFavoriteFailure.None, deleted.Failure);
      Assert.NotNull(deleted.Favorite);
      Assert.NotNull(deleted.Favorite.DeletedAt);
      Assert.Equal(createdAt, deleted.Favorite.CreatedAt);
      Assert.Null(await service.GetByMapboxAsync(
        user.PublicId,
        mapboxId,
        user.PublicId,
        false,
        false,
        CancellationToken.None));

      var tombstone = await service.GetByMapboxAsync(
        user.PublicId,
        mapboxId,
        user.PublicId,
        false,
        true,
        CancellationToken.None);
      Assert.NotNull(tombstone);

      var restored = await service.UpdateByMapboxAsync(
        user.PublicId,
        mapboxId,
        user.PublicId,
        false,
        new UpdateUserFavoriteRequestDto { IsDeleted = false },
        CancellationToken.None);
      Assert.Equal(UserFavoriteFailure.None, restored.Failure);
      Assert.Null(restored.Favorite?.DeletedAt);
      Assert.Equal(createdAt, restored.Favorite?.CreatedAt);
    }

    private static CreateUserFavoriteRequestDto MapboxRequest(
      string mapboxId,
      string name = "Mapbox Cafe",
      string? address = null)
    {
      return new CreateUserFavoriteRequestDto
      {
        MapboxId = mapboxId,
        PlaceName = name,
        PlaceAddress = address,
        PlaceLatitude = 10.3157m,
        PlaceLongitude = 123.8854m
      };
    }
  }
}
