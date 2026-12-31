
using System.Text;
using System.Threading.RateLimiting;
using Amazon.S3;
using backend.Authorization;
using backend.Data;
using backend.Middleware;
using backend.Models;
using backend.Services.Auth;
using backend.Services.Categories;
using backend.Services.History;
using backend.Services.ImageStorage;
using backend.Services.Places;
using backend.Services.PlaceSubmissions;
using backend.Services.Profiles;
using backend.Services.UserFavorites;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;

namespace backend
{
  public class Program
  {
    public static void Main(string[] args)
    {
      var builder = WebApplication.CreateBuilder(args);

      // var tempPath = Path.Combine(Directory.GetCurrentDirectory(), "TempUploads");
      // Directory.CreateDirectory(tempPath);
      // Environment.SetEnvironmentVariable("ASPNETCORE_TEMP", tempPath);

      // Add services to the container.

      var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
      if (string.IsNullOrWhiteSpace(connectionString))
      {
        throw new InvalidOperationException("Connection string 'DefaultConnection' is not configured.");
      }

      builder.Services.AddDbContext<ApplicationDbContext>(options =>
        options.UseSqlServer(connectionString, sqlServerOptions => sqlServerOptions.UseNetTopologySuite()));

      builder.Services.AddDefaultAWSOptions(builder.Configuration.GetAWSOptions());
      builder.Services.AddAWSService<IAmazonS3>();
      builder.Services.AddOptions<StorageOptions>()
        .Bind(builder.Configuration.GetSection(StorageOptions.SectionName))
        .Validate(
          options => !string.IsNullOrWhiteSpace(options.Bucket),
          "Storage:Bucket is required.")
        .Validate(
          options => Uri.TryCreate(options.PublicBaseUrl, UriKind.Absolute, out var publicBaseUri) &&
            publicBaseUri.Scheme == Uri.UriSchemeHttps,
          "Storage:PublicBaseUrl must be an absolute HTTPS URL.")
        .ValidateOnStart();
      builder.Services.AddSingleton<LogoImageProcessor>();
      builder.Services.AddScoped<IImageStorage, S3ImageStorage>();

      builder.Services.AddOptions<JwtOptions>()
        .Bind(builder.Configuration.GetSection(JwtOptions.SectionName))
        .Validate(
          options => !string.IsNullOrWhiteSpace(options.Issuer),
          "Jwt:Issuer is required.")
        .Validate(
          options => !string.IsNullOrWhiteSpace(options.Audience),
          "Jwt:Audience is required.")
        .Validate(
          options => Encoding.UTF8.GetByteCount(options.SigningKey) >= 32,
          "Jwt:SigningKey must be at least 32 bytes.")
        .Validate(
          options => options.ExpirationMinutes > 0,
          "Jwt:ExpirationMinutes must be positive.")
        .ValidateOnStart();

      builder.Services.AddSingleton<IPasswordHasher<User>, PasswordHasher<User>>();
      builder.Services.AddScoped<AuthService>();
      builder.Services.AddScoped<CategoryService>();
      builder.Services.AddScoped<PlaceService>();
      builder.Services.AddScoped<PlaceSubmissionService>();
      builder.Services.AddScoped<HistoryService>();
      builder.Services.AddScoped<UserFavoriteService>();
      builder.Services.AddScoped<ProfileService>();

      builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
        .AddJwtBearer();
      builder.Services.AddOptions<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme)
        .Configure<IOptions<JwtOptions>>((options, jwtOptions) =>
        {
          var jwt = jwtOptions.Value;
          options.MapInboundClaims = false;
          options.TokenValidationParameters = new TokenValidationParameters
          {
            ValidateIssuer = true,
            ValidIssuer = jwt.Issuer,
            ValidateAudience = true,
            ValidAudience = jwt.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.SigningKey)),
            ValidateLifetime = true,
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
            ClockSkew = TimeSpan.FromMinutes(1),
            NameClaimType = "sub",
            RoleClaimType = "role"
          };
        });

      builder.Services.AddAuthorization(options =>
      {
        options.AddPolicy(CategoryPolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(CategoryPolicies.Manage, policy =>
          policy.RequireRole(nameof(UserRole.Admin)));
        options.AddPolicy(PlacePolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(PlacePolicies.Manage, policy =>
          policy.RequireRole(nameof(UserRole.Admin)));
        options.AddPolicy(PlaceSubmissionPolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(PlaceSubmissionPolicies.Create, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(PlaceSubmissionPolicies.Update, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(PlaceSubmissionPolicies.Delete, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(PlaceSubmissionPolicies.Review, policy =>
          policy.RequireRole(nameof(UserRole.Admin)));
        options.AddPolicy(HistoryPolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(HistoryPolicies.Create, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(HistoryPolicies.Clear, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(HistoryPolicies.Update, policy =>
          policy.RequireRole(nameof(UserRole.Admin)));
        options.AddPolicy(HistoryPolicies.Delete, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(UserFavoritePolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(UserFavoritePolicies.Create, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(UserFavoritePolicies.Update, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(UserFavoritePolicies.Delete, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(UserFavoritePolicies.Clear, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(ProfilePolicies.Read, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(ProfilePolicies.Create, policy =>
          policy.RequireRole(nameof(UserRole.Admin)));
        options.AddPolicy(ProfilePolicies.Update, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
        options.AddPolicy(ProfilePolicies.Delete, policy =>
          policy.RequireRole(nameof(UserRole.Member), nameof(UserRole.Admin)));
      });

      builder.Services.AddRateLimiter(options =>
      {
        options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
        options.AddPolicy("auth", httpContext =>
          RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            factory: _ => new FixedWindowRateLimiterOptions
            {
              PermitLimit = 10,
              Window = TimeSpan.FromMinutes(1),
              QueueLimit = 0,
              QueueProcessingOrder = QueueProcessingOrder.OldestFirst,
              AutoReplenishment = true
            }));
      });

      builder.Services.AddControllers();
      // Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi
      builder.Services.AddOpenApi();

      var app = builder.Build();

      // Configure the HTTP request pipeline.
      if (app.Environment.IsDevelopment())
      {
        app.MapOpenApi();
      }

      string[] includedRoutes = new[]
      {
        "/api/health"
      };

      app.UseWhen(
        context => includedRoutes.Any(route => context.Request.Path.StartsWithSegments(route)),
        branch =>
        {
          branch.UseHealthMiddleware();
        }
      );

      app.UseHttpsRedirection();

      app.UseRateLimiter();

      app.UseAuthentication();

      app.UseAuthorization();

      app.MapControllers();

      app.Run();
    }
  }
}
