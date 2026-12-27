using backend.Data;
using backend.DTOs.Places;
using backend.Models;
using backend.Services.ImageStorage;
using backend.Services.Places;
using backend.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace backend.Tests.Services
{
  public class PlaceServiceTests
  {
    private const string OldLogoKey = "old.png";

    [Fact]
    public async Task CreateAsync_WithoutLogo_CreatesPlaceWithNoLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.CreateAsync(
        CreateRequest(category.Code),
        null,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      var response = Assert.IsType<PlaceResponseDto>(result.Place);
      Assert.Null(response.LogoUrl);

      var saved = await dbContext.Places.SingleAsync();
      Assert.Null(saved.LogoKey);
      Assert.Empty(storage.Uploads);
    }

    [Fact]
    public async Task CreateAsync_WithLogo_SavesObjectKeyAndReturnsUrl()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      var result = await service.CreateAsync(
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      var upload = Assert.Single(storage.Uploads);
      Assert.Equal(".png", upload.Extension);
      Assert.Equal("image/png", upload.ContentType);

      var saved = await dbContext.Places.SingleAsync();
      Assert.Equal(upload.Key, saved.LogoKey);
      var response = Assert.IsType<PlaceResponseDto>(result.Place);
      Assert.Equal(storage.GetUrl(upload.Key), response.LogoUrl);
    }

    [Fact]
    public async Task CreateAsync_WithUnsupportedImage_ReturnsValidationErrorWithoutSaving()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = new MemoryStream("GIF89a"u8.ToArray());

      var result = await service.CreateAsync(
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.Validation, result.Failure);
      Assert.Contains("file", result.Errors.Keys);
      Assert.Empty(storage.Uploads);
      Assert.Empty(await dbContext.Places.AsNoTracking().ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WithOversizedImage_ReturnsValidationErrorWithoutSaving()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = new MemoryStream(new byte[ImageUploadLimits.MaxFileBytes + 1]);

      var result = await service.CreateAsync(
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.Validation, result.Failure);
      Assert.Contains("file", result.Errors.Keys);
      Assert.Empty(storage.Uploads);
      Assert.Empty(await dbContext.Places.AsNoTracking().ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WhenStorageIsUnavailable_DoesNotSavePlace()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage { FailUploads = true };
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      var result = await service.CreateAsync(
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.StorageUnavailable, result.Failure);
      Assert.Empty(await dbContext.Places.AsNoTracking().ToListAsync());
    }

    [Fact]
    public async Task CreateAsync_WhenSaveFails_DeletesUploadedLogo()
    {
      var interceptor = new FailingSaveChangesInterceptor { IsEnabled = false };
      using var dbContext = TestDbContextFactory.Create(interceptor);
      var category = await TestData.AddCategoryAsync(dbContext);
      interceptor.IsEnabled = true;
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      await Assert.ThrowsAsync<InvalidOperationException>(() =>
        service.CreateAsync(CreateRequest(category.Code), logo, CancellationToken.None));

      var upload = Assert.Single(storage.Uploads);
      Assert.Contains(upload.Key, storage.DeletedKeys);
      Assert.Empty(await dbContext.Places.AsNoTracking().ToListAsync());
    }

    [Fact]
    public async Task GetByPublicIdAsync_ResolvesStoredLogoUrl()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: OldLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var response = await service.GetByPublicIdAsync(place.PublicId, CancellationToken.None);

      var placeResponse = Assert.IsType<PlaceResponseDto>(response);
      Assert.Equal(storage.GetUrl(OldLogoKey), placeResponse.LogoUrl);
    }

    [Fact]
    public async Task UpdateAsync_WithoutLogo_PreservesLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: OldLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.UpdateAsync(
        place.PublicId,
        UpdateRequest(category.Code),
        null,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      var saved = await dbContext.Places.SingleAsync();
      Assert.Equal(OldLogoKey, saved.LogoKey);
      Assert.Empty(storage.Uploads);
      Assert.Empty(storage.DeletedKeys);
      var response = Assert.IsType<PlaceResponseDto>(result.Place);
      Assert.Equal(storage.GetUrl(OldLogoKey), response.LogoUrl);
    }

    [Fact]
    public async Task UpdateAsync_WithLogo_ReplacesAndCleansUpOldLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: OldLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      var result = await service.UpdateAsync(
        place.PublicId,
        UpdateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      var upload = Assert.Single(storage.Uploads);
      var saved = await dbContext.Places.SingleAsync();
      Assert.Equal(upload.Key, saved.LogoKey);
      Assert.Contains(OldLogoKey, storage.DeletedKeys);
    }

    [Fact]
    public async Task UpdateAsync_WithLogo_DoesNotDeleteObjectSharedBySubmission()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var submitter = await TestData.AddUserAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: OldLogoKey);
      await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        targetPlace: place,
        logoKey: OldLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      var result = await service.UpdateAsync(
        place.PublicId,
        UpdateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      Assert.Empty(storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveLogoAsync_ClearsAndDeletesUnreferencedObject()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: OldLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.RemoveLogoAsync(place.PublicId, CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      var saved = await dbContext.Places.SingleAsync();
      Assert.Null(saved.LogoKey);
      Assert.Contains(OldLogoKey, storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveLogoAsync_WhenLogoIsAbsent_IsNoOp()
    {
      using var dbContext = TestDbContextFactory.Create();
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.RemoveLogoAsync(place.PublicId, CancellationToken.None);

      Assert.Equal(PlaceFailure.None, result.Failure);
      Assert.Empty(storage.DeletedKeys);
    }

    private static PlaceService CreateService(
      ApplicationDbContext dbContext,
      FakeImageStorage storage)
    {
      return new PlaceService(
        dbContext,
        storage,
        new LogoImageProcessor(),
        NullLogger<PlaceService>.Instance);
    }

    private static MemoryStream CreateLogoStream()
    {
      return new MemoryStream(TestImages.CreatePng(
        4,
        4,
        canvas => canvas.Clear(SkiaSharp.SKColors.Red)));
    }

    private static CreatePlaceRequestDto CreateRequest(string categoryCode)
    {
      return new CreatePlaceRequestDto
      {
        CategoryCode = categoryCode,
        Name = "Test Place",
        Latitude = 10.3157m,
        Longitude = 123.8854m
      };
    }

    private static UpdatePlaceRequestDto UpdateRequest(string categoryCode)
    {
      return new UpdatePlaceRequestDto
      {
        CategoryCode = categoryCode,
        Name = "Updated Place",
        Latitude = 10.3157m,
        Longitude = 123.8854m
      };
    }
  }
}
