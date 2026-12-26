using System.Net;
using System.Net.Http.Headers;
using backend.Models;
using Xunit;

namespace backend.Tests.Controllers
{
  public class LogoEndpointAuthorizationTests : IClassFixture<LogoEndpointTestFactory>
  {
    private readonly LogoEndpointTestFactory _factory;

    public LogoEndpointAuthorizationTests(LogoEndpointTestFactory factory)
    {
      _factory = factory;
    }

    [Fact]
    public async Task RemovePlaceLogo_WithoutToken_ReturnsUnauthorized()
    {
      using var client = _factory.CreateClient();

      using var response = await client.DeleteAsync(
        $"/api/places/{Guid.NewGuid()}/logo");

      Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task RemovePlaceLogo_AsMember_ReturnsForbidden()
    {
      using var client = _factory.CreateClient();
      client.DefaultRequestHeaders.Authorization = MemberAuthorization();

      using var response = await client.DeleteAsync(
        $"/api/places/{Guid.NewGuid()}/logo");

      Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task CreatePlaceWithMultipart_AsMember_ReturnsForbidden()
    {
      using var client = _factory.CreateClient();
      client.DefaultRequestHeaders.Authorization = MemberAuthorization();
      using var content = new MultipartFormDataContent();

      using var response = await client.PostAsync("/api/places", content);

      Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task OpenApiDocument_GeneratesWithTheLogoRoutes()
    {
      using var client = _factory.CreateClient();

      using var response = await client.GetAsync("/openapi/v1.json");

      Assert.Equal(HttpStatusCode.OK, response.StatusCode);
      var document = await response.Content.ReadAsStringAsync();
      Assert.Contains("/api/places", document);
      Assert.Contains("/logo", document);
    }

    [Fact]
    public async Task RemoveSubmissionLogo_WithoutToken_ReturnsUnauthorized()
    {
      using var client = _factory.CreateClient();

      using var response = await client.DeleteAsync(
        $"/api/place-submissions/{Guid.NewGuid()}/logo");

      Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    private static AuthenticationHeaderValue MemberAuthorization()
    {
      var token = LogoEndpointTestFactory.CreateToken(
        Guid.NewGuid(),
        nameof(UserRole.Member));
      return new AuthenticationHeaderValue("Bearer", token);
    }
  }
}
