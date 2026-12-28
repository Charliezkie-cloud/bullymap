using backend.DTOs.History;
using backend.Services.History;
using backend.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace backend.Tests.Services
{
  public class HistoryServiceTests
  {
    [Fact]
    public async Task RecordAsync_WithMapboxLocation_RecordsAndRefreshesSnapshot()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new HistoryService(dbContext);
      var mapboxId = "mbx.history.one";
      var firstViewedAt = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);

      var first = await service.RecordAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId, name: "Original Name", address: "Old Address"),
        CancellationToken.None);
      Assert.Equal(HistoryFailure.None, first.Failure);
      Assert.True(first.IsNew);
      var firstResponse = Assert.IsType<HistoryResponseDto>(first.History);
      Assert.Null(firstResponse.PlacePublicId);
      Assert.Equal(mapboxId, firstResponse.MapboxId);
      Assert.Equal(1, firstResponse.ViewCount);
      Assert.Null(firstResponse.CategoryCode);
      Assert.Null(firstResponse.PlacePhone);

      var saved = await dbContext.UserHistories.SingleAsync();
      saved.FirstViewedAt = firstViewedAt;
      saved.LastViewedAt = firstViewedAt;
      await dbContext.SaveChangesAsync();

      var second = await service.RecordAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId, name: "Updated Name", address: null),
        CancellationToken.None);

      Assert.Equal(HistoryFailure.None, second.Failure);
      Assert.False(second.IsNew);
      var secondResponse = Assert.IsType<HistoryResponseDto>(second.History);
      Assert.Equal(2, secondResponse.ViewCount);
      Assert.Equal(firstViewedAt, secondResponse.FirstViewedAt);
      Assert.Equal("Updated Name", secondResponse.PlaceName);
      Assert.Null(secondResponse.PlaceAddress);

      var updated = await dbContext.UserHistories.AsNoTracking().SingleAsync();
      Assert.Equal(2, updated.ViewCount);
      Assert.Equal(firstViewedAt, updated.FirstViewedAt);
      Assert.Equal("Updated Name", updated.Name);
      Assert.Null(updated.Address);
    }

    [Fact]
    public async Task RecordAsync_WithCatalogPlace_ReturnsLivePlaceFields()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, ownerUserId: user.Id);
      place.Address = "Catalog Address";
      place.Phone = "+639171234567";
      place.Email = "catalog@example.com";
      await dbContext.SaveChangesAsync();
      var service = new HistoryService(dbContext);

      var result = await service.RecordAsync(
        user.PublicId,
        false,
        new CreateHistoryRequestDto { PlacePublicId = place.PublicId },
        CancellationToken.None);

      Assert.Equal(HistoryFailure.None, result.Failure);
      var response = Assert.IsType<HistoryResponseDto>(result.History);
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
    public async Task RecordAsync_WithBothLocationSources_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new HistoryService(dbContext);

      var result = await service.RecordAsync(
        user.PublicId,
        false,
        new CreateHistoryRequestDto
        {
          PlacePublicId = Guid.NewGuid(),
          MapboxId = "mbx.history.both"
        },
        CancellationToken.None);

      Assert.Equal(HistoryFailure.Validation, result.Failure);
      Assert.Contains("mapboxId", result.Errors.Keys);
      Assert.Empty(await dbContext.UserHistories.ToListAsync());
    }

    [Fact]
    public async Task RecordAsync_WithIncompleteMapboxLocation_ReturnsRequiredFieldErrors()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var service = new HistoryService(dbContext);

      var result = await service.RecordAsync(
        user.PublicId,
        false,
        new CreateHistoryRequestDto
        {
          MapboxId = "mbx.history.incomplete",
          PlaceName = "Mapbox Cafe",
          PlaceLatitude = 10.3157m
        },
        CancellationToken.None);

      Assert.Equal(HistoryFailure.Validation, result.Failure);
      Assert.Contains("placeLongitude", result.Errors.Keys);
      Assert.Empty(await dbContext.UserHistories.ToListAsync());
    }

    [Fact]
    public async Task GetAsync_WithMapboxHistoryAndDeletedPlaceHistory_ReturnsOnlyMapboxRow()
    {
      using var dbContext = TestDbContextFactory.Create();
      var user = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category);
      var service = new HistoryService(dbContext);
      var mapboxId = "mbx.history.list";

      await service.RecordAsync(
        user.PublicId,
        false,
        MapboxRequest(mapboxId),
        CancellationToken.None);
      await service.RecordAsync(
        user.PublicId,
        false,
        new CreateHistoryRequestDto { PlacePublicId = place.PublicId },
        CancellationToken.None);
      place.DeletedAt = DateTime.UtcNow;
      await dbContext.SaveChangesAsync();

      var histories = await service.GetAsync(
        user.PublicId,
        false,
        false,
        CancellationToken.None);

      var history = Assert.Single(histories);
      Assert.Equal(mapboxId, history.MapboxId);
      Assert.Null(history.PlacePublicId);
      Assert.Equal("Mapbox Cafe", history.PlaceName);
    }

    private static CreateHistoryRequestDto MapboxRequest(
      string mapboxId,
      string name = "Mapbox Cafe",
      string? address = null)
    {
      return new CreateHistoryRequestDto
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
