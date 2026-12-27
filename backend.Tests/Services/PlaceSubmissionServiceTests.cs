using backend.Data;
using backend.DTOs.PlaceSubmissions;
using backend.Models;
using backend.Services.ImageStorage;
using backend.Services.PlaceSubmissions;
using backend.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace backend.Tests.Services
{
  public class PlaceSubmissionServiceTests
  {
    private const string SubmittedLogoKey = "submitted.png";
    private const string PlaceLogoKey = "place.png";

    [Fact]
    public async Task CreateAsync_WithLogo_SavesObjectKeyAndReturnsUrl()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = CreateLogoStream();

      var result = await service.CreateAsync(
        submitter.PublicId,
        false,
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var upload = Assert.Single(storage.Uploads);
      var saved = await dbContext.PlaceSubmissions.SingleAsync();
      Assert.Equal(upload.Key, saved.LogoKey);
      var response = Assert.IsType<PlaceSubmissionResponseDto>(result.Submission);
      Assert.Equal(storage.GetUrl(upload.Key), response.LogoUrl);
    }

    [Fact]
    public async Task CreateAsync_WithUnsupportedImage_DoesNotSaveSubmission()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);
      using var logo = new MemoryStream("GIF89a"u8.ToArray());

      var result = await service.CreateAsync(
        submitter.PublicId,
        false,
        CreateRequest(category.Code),
        logo,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.Validation, result.Failure);
      Assert.Contains("file", result.Errors.Keys);
      Assert.Empty(storage.Uploads);
      Assert.Empty(await dbContext.PlaceSubmissions.AsNoTracking().ToListAsync());
    }

    [Fact]
    public async Task GetByPublicIdAsync_ResolvesStoredLogoUrl()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var response = await service.GetByPublicIdAsync(
        submission.PublicId,
        submitter.PublicId,
        false,
        CancellationToken.None);

      var submissionResponse = Assert.IsType<PlaceSubmissionResponseDto>(response);
      Assert.Equal(storage.GetUrl(SubmittedLogoKey), submissionResponse.LogoUrl);
    }

    [Fact]
    public async Task UpdateAsync_WithoutLogo_PreservesLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.UpdateAsync(
        submission.PublicId,
        submitter.PublicId,
        false,
        UpdateRequest(category.Code),
        null,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var saved = await dbContext.PlaceSubmissions.SingleAsync();
      Assert.Equal(SubmittedLogoKey, saved.LogoKey);
      Assert.Empty(storage.Uploads);
      Assert.Empty(storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveLogoAsync_ByAnotherMember_ReturnsNotFoundWithoutDeleting()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var otherMember = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.RemoveLogoAsync(
        submission.PublicId,
        otherMember.PublicId,
        false,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.NotFound, result.Failure);
      var saved = await dbContext.PlaceSubmissions.AsNoTracking().SingleAsync();
      Assert.Equal(SubmittedLogoKey, saved.LogoKey);
      Assert.Empty(storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveLogoAsync_ByOwner_ClearsAndDeletesStagedLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.RemoveLogoAsync(
        submission.PublicId,
        submitter.PublicId,
        false,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var saved = await dbContext.PlaceSubmissions.AsNoTracking().SingleAsync();
      Assert.Null(saved.LogoKey);
      Assert.Contains(SubmittedLogoKey, storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveLogoAsync_ByMemberOnNonPendingSubmission_ReturnsNotPending()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var reviewer = await TestData.AddUserAsync(dbContext, UserRole.Admin);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey,
        status: PlaceSubmissionStatus.Approved,
        reviewer: reviewer);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.RemoveLogoAsync(
        submission.PublicId,
        submitter.PublicId,
        false,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.NotPending, result.Failure);
      Assert.Empty(storage.DeletedKeys);
    }

    [Fact]
    public async Task ApproveAsync_NewListingWithLogo_CopiesLogoToPlace()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var reviewer = await TestData.AddUserAsync(dbContext, UserRole.Admin);
      var category = await TestData.AddCategoryAsync(dbContext);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.ApproveAsync(
        submission.PublicId,
        reviewer.PublicId,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var copy = Assert.Single(storage.Copies);
      Assert.Equal(SubmittedLogoKey, copy.SourceKey);
      var place = await dbContext.Places.AsNoTracking().SingleAsync();
      Assert.Equal(copy.DestinationKey, place.LogoKey);
      var savedSubmission = await dbContext.PlaceSubmissions.AsNoTracking().SingleAsync();
      Assert.Equal(SubmittedLogoKey, savedSubmission.LogoKey);
    }

    [Fact]
    public async Task ApproveAsync_EditWithoutLogo_PreservesPlaceLogo()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var reviewer = await TestData.AddUserAsync(dbContext, UserRole.Admin);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: PlaceLogoKey);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        targetPlace: place);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.ApproveAsync(
        submission.PublicId,
        reviewer.PublicId,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var savedPlace = await dbContext.Places.AsNoTracking().SingleAsync();
      Assert.Equal(PlaceLogoKey, savedPlace.LogoKey);
      Assert.Empty(storage.Copies);
      Assert.Empty(storage.DeletedKeys);
    }

    [Fact]
    public async Task ApproveAsync_EditWithLogo_ReplacesPlaceLogoAndDeletesOldObject()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var reviewer = await TestData.AddUserAsync(dbContext, UserRole.Admin);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: PlaceLogoKey);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        targetPlace: place,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage();
      var service = CreateService(dbContext, storage);

      var result = await service.ApproveAsync(
        submission.PublicId,
        reviewer.PublicId,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.None, result.Failure);
      var copy = Assert.Single(storage.Copies);
      Assert.Equal(SubmittedLogoKey, copy.SourceKey);
      var savedPlace = await dbContext.Places.AsNoTracking().SingleAsync();
      Assert.Equal(copy.DestinationKey, savedPlace.LogoKey);
      Assert.Contains(PlaceLogoKey, storage.DeletedKeys);
    }

    [Fact]
    public async Task ApproveAsync_WhenCopyFails_DoesNotApproveOrChangePlace()
    {
      using var dbContext = TestDbContextFactory.Create();
      var submitter = await TestData.AddUserAsync(dbContext);
      var reviewer = await TestData.AddUserAsync(dbContext, UserRole.Admin);
      var category = await TestData.AddCategoryAsync(dbContext);
      var place = await TestData.AddPlaceAsync(dbContext, category, logoKey: PlaceLogoKey);
      var submission = await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        targetPlace: place,
        logoKey: SubmittedLogoKey);
      var storage = new FakeImageStorage { FailCopies = true };
      var service = CreateService(dbContext, storage);

      var result = await service.ApproveAsync(
        submission.PublicId,
        reviewer.PublicId,
        CancellationToken.None);

      Assert.Equal(PlaceSubmissionFailure.StorageUnavailable, result.Failure);
      var savedSubmission = await dbContext.PlaceSubmissions.AsNoTracking().SingleAsync();
      Assert.Equal(PlaceSubmissionStatus.Pending, savedSubmission.Status);
      var savedPlace = await dbContext.Places.AsNoTracking().SingleAsync();
      Assert.Equal(PlaceLogoKey, savedPlace.LogoKey);
      Assert.Empty(storage.DeletedKeys);
    }

    private static PlaceSubmissionService CreateService(
      ApplicationDbContext dbContext,
      FakeImageStorage storage)
    {
      return new PlaceSubmissionService(
        dbContext,
        storage,
        new LogoImageProcessor(),
        NullLogger<PlaceSubmissionService>.Instance);
    }

    private static MemoryStream CreateLogoStream()
    {
      return new MemoryStream(TestImages.CreatePng(
        4,
        4,
        canvas => canvas.Clear(SkiaSharp.SKColors.Green)));
    }

    private static CreatePlaceSubmissionRequestDto CreateRequest(string categoryCode)
    {
      return new CreatePlaceSubmissionRequestDto
      {
        CategoryCode = categoryCode,
        Name = "Test Submission",
        Latitude = 10.3157m,
        Longitude = 123.8854m
      };
    }

    private static UpdatePlaceSubmissionRequestDto UpdateRequest(string categoryCode)
    {
      return new UpdatePlaceSubmissionRequestDto
      {
        CategoryCode = categoryCode,
        Name = "Updated Submission",
        Latitude = 10.3157m,
        Longitude = 123.8854m
      };
    }
  }
}
