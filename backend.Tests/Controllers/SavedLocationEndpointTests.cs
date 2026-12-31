using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using backend.Data;
using backend.DTOs.History;
using backend.DTOs.UserFavorites;
using backend.Models;
using backend.Tests.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace backend.Tests.Controllers
{
  public class SavedLocationEndpointTests : IClassFixture<LogoEndpointTestFactory>
  {
    private readonly LogoEndpointTestFactory _factory;

    public SavedLocationEndpointTests(LogoEndpointTestFactory factory)
    {
      _factory = factory;
    }

    [Fact]
    public async Task FavoriteMapbox_CanCreateReadAndSoftDelete()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      var mapboxId = $"mbx.endpoint.favorite.{Guid.NewGuid():N}";

      using var createResponse = await client.PostAsJsonAsync(
        "/api/favorites",
        new CreateUserFavoriteRequestDto
        {
          MapboxId = mapboxId,
          PlaceName = "Mapbox Endpoint Cafe",
          PlaceAddress = "2 Mapbox Road",
          PlaceLatitude = 10.3157m,
          PlaceLongitude = 123.8854m
        });

      Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);
      var created = await createResponse.Content.ReadFromJsonAsync<UserFavoriteResponseDto>();
      Assert.NotNull(created);
      Assert.Equal(member.PublicId, created.UserPublicId);
      Assert.Null(created.PlacePublicId);
      Assert.Equal(mapboxId, created.MapboxId);
      Assert.Equal("Mapbox Endpoint Cafe", created.PlaceName);
      Assert.Equal("2 Mapbox Road", created.PlaceAddress);
      Assert.Equal(10.3157m, created.PlaceLatitude);
      Assert.Equal(123.8854m, created.PlaceLongitude);
      Assert.Null(created.PlacePhone);
      Assert.Null(created.PlaceEmail);
      Assert.Null(created.CategoryCode);

      var route = $"/api/favorites/{member.PublicId}/mapbox/{Uri.EscapeDataString(mapboxId)}";
      using var readResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.OK, readResponse.StatusCode);
      var read = await readResponse.Content.ReadFromJsonAsync<UserFavoriteResponseDto>();
      Assert.NotNull(read);
      Assert.Equal(mapboxId, read.MapboxId);

      using var deleteResponse = await client.DeleteAsync(route);
      Assert.Equal(HttpStatusCode.NoContent, deleteResponse.StatusCode);

      using var missingResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.NotFound, missingResponse.StatusCode);
    }

    [Fact]
    public async Task FavoritePlace_CanCreateReadAndStillReturnsCatalogFields()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var place = await SeedPlaceAsync(member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var createResponse = await client.PostAsJsonAsync(
        "/api/favorites",
        new CreateUserFavoriteRequestDto { PlacePublicId = place.PublicId });

      Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);
      var created = await createResponse.Content.ReadFromJsonAsync<UserFavoriteResponseDto>();
      Assert.NotNull(created);
      Assert.Equal(place.PublicId, created.PlacePublicId);
      Assert.Null(created.MapboxId);
      Assert.Equal(place.Name, created.PlaceName);
      Assert.Equal(place.Address, created.PlaceAddress);
      Assert.Equal(place.Phone, created.PlacePhone);
      Assert.Equal(place.Email, created.PlaceEmail);
      Assert.Equal("CAFE", created.CategoryCode);
      Assert.Equal(member.PublicId, created.OwnerUserId);

      using var readResponse = await client.GetAsync(
        $"/api/favorites/{member.PublicId}/{place.PublicId}");
      Assert.Equal(HttpStatusCode.OK, readResponse.StatusCode);
    }

    [Fact]
    public async Task CreateFavorite_WithoutLocationSource_ReturnsValidation()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.PostAsJsonAsync(
        "/api/favorites",
        new CreateUserFavoriteRequestDto { PlaceName = "No Source" });

      Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task FavoriteMapbox_AsMember_WhenTargetIsAnotherUser_IsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      var admin = await SeedUserAsync(UserRole.Admin);
      var mapboxId = $"mbx.endpoint.private.{Guid.NewGuid():N}";
      await SeedFavoriteAsync(other, mapboxId);
      var route = $"/api/favorites/{other.PublicId}/mapbox/{Uri.EscapeDataString(mapboxId)}";

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      using var unreadableResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.NotFound, unreadableResponse.StatusCode);

      using var updateResponse = await client.PutAsJsonAsync(
        route,
        new UpdateUserFavoriteRequestDto { IsDeleted = true });
      Assert.Equal(HttpStatusCode.NotFound, updateResponse.StatusCode);

      using var deleteResponse = await client.DeleteAsync(route);
      Assert.Equal(HttpStatusCode.NotFound, deleteResponse.StatusCode);

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(admin.PublicId, UserRole.Admin);
      using var adminResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.OK, adminResponse.StatusCode);
    }

    [Fact]
    public async Task HistoryMapbox_CanRecordReadUpdateAndDelete()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var admin = await SeedUserAsync(UserRole.Admin);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      var mapboxId = $"mbx.endpoint.history.{Guid.NewGuid():N}";
      var request = new CreateHistoryRequestDto
      {
        MapboxId = mapboxId,
        PlaceName = "Mapbox History Cafe",
        PlaceAddress = "3 History Lane",
        PlaceLatitude = 10.3157m,
        PlaceLongitude = 123.8854m
      };

      using var firstResponse = await client.PostAsJsonAsync("/api/history", request);
      Assert.Equal(HttpStatusCode.Created, firstResponse.StatusCode);
      var first = await firstResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(first);
      Assert.Null(first.PlacePublicId);
      Assert.Equal(mapboxId, first.MapboxId);
      Assert.Equal(1, first.ViewCount);
      Assert.Null(first.PlacePhone);
      Assert.Null(first.CategoryCode);

      using var secondResponse = await client.PostAsJsonAsync("/api/history", request);
      Assert.Equal(HttpStatusCode.OK, secondResponse.StatusCode);
      var second = await secondResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(second);
      Assert.Equal(2, second.ViewCount);

      var route = $"/api/history/{member.PublicId}/mapbox/{Uri.EscapeDataString(mapboxId)}";
      using var readResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.OK, readResponse.StatusCode);
      var read = await readResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(read);
      Assert.Equal(2, read.ViewCount);

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(admin.PublicId, UserRole.Admin);
      var firstViewedAt = DateTime.UtcNow.AddMinutes(-2);
      var lastViewedAt = DateTime.UtcNow.AddMinutes(-1);
      using var updateResponse = await client.PutAsJsonAsync(
        route,
        new UpdateHistoryRequestDto
        {
          FirstViewedAt = firstViewedAt,
          LastViewedAt = lastViewedAt,
          ViewCount = 7,
          IsDeleted = false
        });
      Assert.Equal(HttpStatusCode.OK, updateResponse.StatusCode);
      var updated = await updateResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(updated);
      Assert.Equal(7, updated.ViewCount);

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      using var deleteResponse = await client.DeleteAsync(route);
      Assert.Equal(HttpStatusCode.NoContent, deleteResponse.StatusCode);

      using var tombstoneResponse = await client.GetAsync($"{route}?includeDeleted=true");
      Assert.Equal(HttpStatusCode.OK, tombstoneResponse.StatusCode);
      var tombstone = await tombstoneResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(tombstone);
      Assert.NotNull(tombstone.DeletedAt);
    }

    [Fact]
    public async Task HistoryPlace_AsMember_CanDeleteOwnRow()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var place = await SeedPlaceAsync(member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var createResponse = await client.PostAsJsonAsync(
        "/api/history",
        new CreateHistoryRequestDto { PlacePublicId = place.PublicId });
      Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);

      var route = $"/api/history/{member.PublicId}/{place.PublicId}";
      using var deleteResponse = await client.DeleteAsync(route);
      Assert.Equal(HttpStatusCode.NoContent, deleteResponse.StatusCode);

      using var tombstoneResponse = await client.GetAsync($"{route}?includeDeleted=true");
      Assert.Equal(HttpStatusCode.OK, tombstoneResponse.StatusCode);
      var tombstone = await tombstoneResponse.Content.ReadFromJsonAsync<HistoryResponseDto>();
      Assert.NotNull(tombstone);
      Assert.NotNull(tombstone.DeletedAt);
    }

    [Fact]
    public async Task HistoryMapbox_AsMember_WhenTargetIsAnotherUser_IsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      var admin = await SeedUserAsync(UserRole.Admin);
      var mapboxId = $"mbx.endpoint.private.history.{Guid.NewGuid():N}";
      await SeedHistoryAsync(other, mapboxId);
      var route = $"/api/history/{other.PublicId}/mapbox/{Uri.EscapeDataString(mapboxId)}";

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      using var unreadableResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.NotFound, unreadableResponse.StatusCode);

      using var unownedDeleteResponse = await client.DeleteAsync(route);
      Assert.Equal(HttpStatusCode.NotFound, unownedDeleteResponse.StatusCode);

      client.DefaultRequestHeaders.Authorization = AuthorizationFor(admin.PublicId, UserRole.Admin);
      using var adminResponse = await client.GetAsync(route);
      Assert.Equal(HttpStatusCode.OK, adminResponse.StatusCode);
    }

    private async Task<User> SeedUserAsync(UserRole role)
    {
      using var scope = _factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddUserAsync(dbContext, role);
    }

    private async Task<Place> SeedPlaceAsync(User owner)
    {
      using var scope = _factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(
        dbContext,
        category,
        ownerUserId: owner.Id);
      place.Address = "Catalog Address";
      place.Phone = "+639171234567";
      place.Email = "catalog@example.com";
      await dbContext.SaveChangesAsync();
      return place;
    }

    private async Task SeedFavoriteAsync(User user, string mapboxId)
    {
      using var scope = _factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var now = DateTime.UtcNow;
      dbContext.UserFavorites.Add(new UserFavorite
      {
        UserId = user.Id,
        MapboxId = mapboxId,
        Name = "Private Favorite",
        Latitude = 10.3157m,
        Longitude = 123.8854m,
        CreatedAt = now,
        UpdatedAt = now
      });
      await dbContext.SaveChangesAsync();
    }

    private async Task SeedHistoryAsync(User user, string mapboxId)
    {
      using var scope = _factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var now = DateTime.UtcNow;
      dbContext.UserHistories.Add(new UserHistory
      {
        UserId = user.Id,
        MapboxId = mapboxId,
        Name = "Private History",
        Latitude = 10.3157m,
        Longitude = 123.8854m,
        FirstViewedAt = now,
        LastViewedAt = now,
        ViewCount = 1,
        UpdatedAt = now
      });
      await dbContext.SaveChangesAsync();
    }

    private static AuthenticationHeaderValue AuthorizationFor(Guid publicId, UserRole role)
    {
      var token = LogoEndpointTestFactory.CreateToken(publicId, role.ToString());
      return new AuthenticationHeaderValue("Bearer", token);
    }
  }
}
