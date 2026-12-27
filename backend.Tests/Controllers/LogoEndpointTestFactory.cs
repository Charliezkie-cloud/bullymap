using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using backend.Data;
using backend.Services.ImageStorage;
using backend.Tests.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;
using Microsoft.IdentityModel.Tokens;

namespace backend.Tests.Controllers
{
  public sealed class LogoEndpointTestFactory : WebApplicationFactory<backend.Program>
  {
    public const string Issuer = "bullymap-tests";
    public const string Audience = "bullymap-tests";
    public const string SigningKey = "bullymap-tests-signing-key-that-is-long-enough";
    public const string PublicBaseUrl = "https://cdn.example.test";

    private readonly DbContextOptions<ApplicationDbContext> _dbOptions;

    public LogoEndpointTestFactory()
    {
      _dbOptions = new DbContextOptionsBuilder<ApplicationDbContext>()
        .UseInMemoryDatabase($"bullymap-api-tests-{Guid.NewGuid():N}")
        .Options;
      ClientOptions.BaseAddress = new Uri("https://localhost");
    }

    public FakeImageStorage Storage { get; } = new();

    public static string CreateToken(Guid publicId, string role)
    {
      var claims = new[]
      {
        new Claim("sub", publicId.ToString()),
        new Claim("role", role)
      };
      var token = new JwtSecurityToken(
        issuer: Issuer,
        audience: Audience,
        claims: claims,
        notBefore: DateTime.UtcNow,
        expires: DateTime.UtcNow.AddMinutes(5),
        signingCredentials: new SigningCredentials(
          new SymmetricSecurityKey(Encoding.UTF8.GetBytes(SigningKey)),
          SecurityAlgorithms.HmacSha256));
      return new JwtSecurityTokenHandler().WriteToken(token);
    }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
      builder.UseEnvironment("Development");
      builder.ConfigureAppConfiguration((_, configuration) =>
      {
        configuration.AddInMemoryCollection(new Dictionary<string, string?>
        {
          ["ConnectionStrings:DefaultConnection"] =
            "Server=localhost;Database=BullyMapTests;Trusted_Connection=True;TrustServerCertificate=True;",
          ["Jwt:Issuer"] = Issuer,
          ["Jwt:Audience"] = Audience,
          ["Jwt:SigningKey"] = SigningKey,
          ["Jwt:ExpirationMinutes"] = "60",
          ["AWS:Region"] = "ap-southeast-1",
          ["Storage:Bucket"] = "bullymap-tests",
          ["Storage:PublicBaseUrl"] = PublicBaseUrl
        });
      });
      builder.ConfigureTestServices(services =>
      {
        services.RemoveAll<ApplicationDbContext>();
        services.RemoveAll<DbContextOptions<ApplicationDbContext>>();
        services.RemoveAll<IImageStorage>();
        services.AddSingleton<DbContextOptions<ApplicationDbContext>>(_dbOptions);
        services.AddScoped<ApplicationDbContext>(_ =>
          new TestApplicationDbContext(_dbOptions));
        services.AddSingleton<IImageStorage>(Storage);
      });
    }
  }
}
