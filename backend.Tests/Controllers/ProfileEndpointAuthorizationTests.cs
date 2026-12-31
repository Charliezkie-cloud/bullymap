using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using backend.Data;
using backend.DTOs.Profiles;
using backend.Models;
using backend.Tests.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace backend.Tests.Controllers
{
  public class ProfileEndpointAuthorizationTests : IClassFixture<LogoEndpointTestFactory>
  {
    private readonly LogoEndpointTestFactory _factory;

    public ProfileEndpointAuthorizationTests(LogoEndpointTestFactory factory)
    {
      _factory = factory;
    }

    [Fact]
    public async Task GetProfiles_WithoutToken_ReturnsUnauthorized()
    {
      using var client = _factory.CreateClient();

      using var response = await client.GetAsync("/api/profiles");

      Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task CreateProfile_AsMember_ReturnsForbidden()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.PostAsJsonAsync(
        "/api/profiles",
        CreateRequest());

      Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task CreateProfile_AsAdmin_ReturnsCreated()
    {
      using var client = _factory.CreateClient();
      var admin = await SeedUserAsync(UserRole.Admin);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(admin.PublicId, UserRole.Admin);
      var request = CreateRequest();

      using var response = await client.PostAsJsonAsync("/api/profiles", request);

      Assert.Equal(HttpStatusCode.Created, response.StatusCode);
      var profile = await response.Content.ReadFromJsonAsync<ProfileResponseDto>();
      Assert.NotNull(profile);
      Assert.Equal(request.Email, profile.Email);
      Assert.Equal(nameof(UserRole.Member), profile.Role);
    }

    [Fact]
    public async Task GetProfiles_AsMember_ReturnsOnlyOwnProfile()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.GetAsync("/api/profiles");

      Assert.Equal(HttpStatusCode.OK, response.StatusCode);
      var profiles = await response.Content.ReadFromJsonAsync<ProfileResponseDto[]>();
      Assert.NotNull(profiles);
      var profile = Assert.Single(profiles);
      Assert.Equal(member.PublicId, profile.UserPublicId);
    }

    [Fact]
    public async Task GetProfile_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.GetAsync($"/api/profiles/{other.PublicId}");

      Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task UpdateProfile_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.PutAsJsonAsync(
        $"/api/profiles/{other.PublicId}",
        UpdateRequest());

      Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task UpdatePassword_AsMember_ChangesOwnPassword_ReturnsNoContent()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.PutAsJsonAsync(
        $"/api/profiles/{member.PublicId}/password",
        PasswordRequest());

      Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
    }

    [Fact]
    public async Task UpdatePassword_AsMember_WithMissingConfirmation_ReturnsBadRequest()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);
      var request = PasswordRequest();
      request.ConfirmPassword = null;

      using var response = await client.PutAsJsonAsync(
        $"/api/profiles/{member.PublicId}/password",
        request);

      Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task UpdatePassword_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.PutAsJsonAsync(
        $"/api/profiles/{other.PublicId}/password",
        PasswordRequest());

      Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task DeleteProfile_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var client = _factory.CreateClient();
      var member = await SeedUserAsync(UserRole.Member);
      var other = await SeedUserAsync(UserRole.Member);
      client.DefaultRequestHeaders.Authorization = AuthorizationFor(member.PublicId, UserRole.Member);

      using var response = await client.DeleteAsync($"/api/profiles/{other.PublicId}");

      Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    private async Task<User> SeedUserAsync(UserRole role)
    {
      using var scope = _factory.Services.CreateScope();
      var dbContext = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
      return await TestData.AddUserWithProfileAsync(dbContext, role: role);
    }

    private static AuthenticationHeaderValue AuthorizationFor(Guid publicId, UserRole role)
    {
      var token = LogoEndpointTestFactory.CreateToken(publicId, role.ToString());
      return new AuthenticationHeaderValue("Bearer", token);
    }

    private static CreateProfileRequestDto CreateRequest()
    {
      return new CreateProfileRequestDto
      {
        Email = $"created.{Guid.NewGuid():N}@example.com",
        Password = "Example-pass-2026!",
        FirstName = "Created",
        LastName = "User"
      };
    }

    private static UpdateProfileRequestDto UpdateRequest()
    {
      return new UpdateProfileRequestDto
      {
        FirstName = "Updated",
        LastName = "User"
      };
    }

    private static UpdatePasswordRequestDto PasswordRequest()
    {
      return new UpdatePasswordRequestDto
      {
        CurrentPassword = "Example-pass-2026!",
        NewPassword = "New-Example-pass-2026!",
        ConfirmPassword = "New-Example-pass-2026!"
      };
    }
  }
}
