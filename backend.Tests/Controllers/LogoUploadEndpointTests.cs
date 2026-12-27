using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using backend.Data;
using backend.Models;
using backend.Services.ImageStorage;
using backend.Tests.Infrastructure;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace backend.Tests.Controllers
{
  public class LogoUploadEndpointTests
  {
    private const string ExistingLogoKey = "existing.png";

    [Fact]
    public async Task CreatePlace_WithJsonBody_StillWorksWithoutLogo()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();
      var name = $"JSON Place {Guid.NewGuid():N}";

      using var response = await client.PostAsJsonAsync("/api/places", new
      {
        categoryCode = category.Code,
        name,
        latitude = 10.3157m,
        longitude = 123.8854m
      });

      Assert.Equal(HttpStatusCode.Created, response.StatusCode);
      var body = await response.Content.ReadAsStringAsync();
      Assert.Contains("\"logoUrl\"", body);
      Assert.DoesNotContain("logoKey", body);

      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var place = await dbContext.Places.SingleAsync(item => item.Name == name);
      Assert.Null(place.LogoKey);
      Assert.Empty(factory.Storage.Uploads);
    }

    [Fact]
    public async Task CreatePlace_WithMultipartLogo_StoresLogo()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();
      var name = $"Multipart Place {Guid.NewGuid():N}";
      using var content = CreatePlaceForm(category.Code, name, includeFile: true);

      using var response = await client.PostAsync("/api/places", content);

      Assert.Equal(HttpStatusCode.Created, response.StatusCode);
      var upload = Assert.Single(factory.Storage.Uploads);
      var body = await response.Content.ReadAsStringAsync();
      Assert.Contains("\"logoUrl\"", body);
      Assert.DoesNotContain("logoKey", body);

      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var place = await dbContext.Places.SingleAsync(item => item.Name == name);
      Assert.Equal(upload.Key, place.LogoKey);
    }

    [Fact]
    public async Task CreatePlace_WithOversizedLogo_ReturnsPayloadTooLarge()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();
      using var content = CreatePlaceForm(
        category.Code,
        $"Oversized Place {Guid.NewGuid():N}",
        includeFile: false);
      var image = new ByteArrayContent(new byte[ImageUploadLimits.MaxFileBytes + 1]);
      image.Headers.ContentType = new MediaTypeHeaderValue("image/png");
      content.Add(image, "file", "logo.png");

      using var response = await client.PostAsync("/api/places", content);

      Assert.Equal(HttpStatusCode.RequestEntityTooLarge, response.StatusCode);
      Assert.Empty(factory.Storage.Uploads);
    }

    [Fact]
    public async Task UpdatePlace_WithMultipartWithoutFile_PreservesLogo()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      var place = await SeedPlaceAsync(factory, category, ExistingLogoKey);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();
      using var content = CreatePlaceForm(
        category.Code,
        $"Updated Place {Guid.NewGuid():N}",
        includeFile: false);

      using var response = await client.PutAsync($"/api/places/{place.PublicId}", content);

      Assert.Equal(HttpStatusCode.OK, response.StatusCode);
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var savedPlace = await dbContext.Places.SingleAsync(item => item.Id == place.Id);
      Assert.Equal(ExistingLogoKey, savedPlace.LogoKey);
      Assert.Empty(factory.Storage.Uploads);
      Assert.Empty(factory.Storage.DeletedKeys);
    }

    [Fact]
    public async Task UpdatePlace_WithMultipartFile_ReplacesLogo()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      var place = await SeedPlaceAsync(factory, category, ExistingLogoKey);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();
      using var content = CreatePlaceForm(
        category.Code,
        $"Updated Place {Guid.NewGuid():N}",
        includeFile: true);

      using var response = await client.PutAsync($"/api/places/{place.PublicId}", content);

      Assert.Equal(HttpStatusCode.OK, response.StatusCode);
      var upload = Assert.Single(factory.Storage.Uploads);
      Assert.Contains(ExistingLogoKey, factory.Storage.DeletedKeys);
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var savedPlace = await dbContext.Places.SingleAsync(item => item.Id == place.Id);
      Assert.Equal(upload.Key, savedPlace.LogoKey);
    }

    [Fact]
    public async Task CreateSubmission_WithMultipartLogo_StoresLogo()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      var submitter = await SeedMemberAsync(factory);
      client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
        "Bearer",
        LogoEndpointTestFactory.CreateToken(
          submitter.PublicId,
          nameof(UserRole.Member)));
      var name = $"Multipart Submission {Guid.NewGuid():N}";
      using var content = CreateSubmissionForm(category.Code, name);
      AddLogoFile(content);

      using var response = await client.PostAsync("/api/place-submissions", content);

      Assert.Equal(HttpStatusCode.Created, response.StatusCode);
      var upload = Assert.Single(factory.Storage.Uploads);
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var submission = await dbContext.PlaceSubmissions.SingleAsync(item => item.Name == name);
      Assert.Equal(upload.Key, submission.LogoKey);
    }

    [Fact]
    public async Task RemovePlaceLogo_AsAdmin_ReturnsNoContentAndDeletesObject()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      var place = await SeedPlaceAsync(factory, category, ExistingLogoKey);
      client.DefaultRequestHeaders.Authorization = AdminAuthorization();

      using var response = await client.DeleteAsync($"/api/places/{place.PublicId}/logo");

      Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var savedPlace = await dbContext.Places.SingleAsync(item => item.Id == place.Id);
      Assert.Null(savedPlace.LogoKey);
      Assert.Contains(ExistingLogoKey, factory.Storage.DeletedKeys);
    }

    [Fact]
    public async Task RemoveSubmissionLogo_AsSubmitter_ReturnsNoContentAndDeletesObject()
    {
      using var factory = new LogoEndpointTestFactory();
      using var client = factory.CreateClient();
      var category = await SeedCategoryAsync(factory);
      var submitter = await SeedMemberAsync(factory);
      var submission = await SeedSubmissionAsync(
        factory,
        submitter,
        category,
        ExistingLogoKey);
      client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
        "Bearer",
        LogoEndpointTestFactory.CreateToken(
          submitter.PublicId,
          nameof(UserRole.Member)));

      using var response = await client.DeleteAsync(
        $"/api/place-submissions/{submission.PublicId}/logo");

      Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      var savedSubmission = await dbContext.PlaceSubmissions
        .SingleAsync(item => item.Id == submission.Id);
      Assert.Null(savedSubmission.LogoKey);
      Assert.Contains(ExistingLogoKey, factory.Storage.DeletedKeys);
    }

    private static AuthenticationHeaderValue AdminAuthorization()
    {
      var token = LogoEndpointTestFactory.CreateToken(
        Guid.NewGuid(),
        nameof(UserRole.Admin));
      return new AuthenticationHeaderValue("Bearer", token);
    }

    private static async Task<Category> SeedCategoryAsync(LogoEndpointTestFactory factory)
    {
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddCategoryAsync(
        dbContext,
        $"API_{Guid.NewGuid():N}");
    }

    private static async Task<Place> SeedPlaceAsync(
      LogoEndpointTestFactory factory,
      Category category,
      string logoKey)
    {
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddPlaceAsync(dbContext, category, logoKey: logoKey);
    }

    private static async Task<User> SeedMemberAsync(LogoEndpointTestFactory factory)
    {
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddUserAsync(dbContext);
    }

    private static async Task<PlaceSubmission> SeedSubmissionAsync(
      LogoEndpointTestFactory factory,
      User submitter,
      Category category,
      string logoKey)
    {
      using var scope = factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddSubmissionAsync(
        dbContext,
        submitter,
        category,
        logoKey: logoKey);
    }

    private static MultipartFormDataContent CreatePlaceForm(
      string categoryCode,
      string name,
      bool includeFile)
    {
      var content = CreateSubmissionForm(categoryCode, name);
      if (includeFile)
      {
        AddLogoFile(content);
      }

      return content;
    }

    private static void AddLogoFile(MultipartFormDataContent content)
    {
      var image = new ByteArrayContent(TestImages.CreatePng(
        4,
        4,
        canvas => canvas.Clear(SkiaSharp.SKColors.Blue)));
      image.Headers.ContentType = new MediaTypeHeaderValue("image/png");
      content.Add(image, "file", "logo.png");
    }

    private static MultipartFormDataContent CreateSubmissionForm(
      string categoryCode,
      string name)
    {
      var content = new MultipartFormDataContent();
      content.Add(new StringContent(categoryCode), "categoryCode");
      content.Add(new StringContent(name), "name");
      content.Add(new StringContent("10.3157"), "latitude");
      content.Add(new StringContent("123.8854"), "longitude");
      return content;
    }
  }
}
