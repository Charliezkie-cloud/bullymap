using backend.Data;
using backend.DTOs.Auth;
using backend.Models;
using backend.Services.Auth;
using backend.Tests.Infrastructure;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace backend.Tests.Services
{
  public class AuthServiceTests
  {
    private const string Password = "Example-pass-2026!";

    [Fact]
    public async Task RegisterAsync_WithoutPasswordConfirmation_ReturnsValidationError()
    {
      using var dbContext = TestDbContextFactory.Create();
      var request = ValidRequest();
      request.ConfirmPassword = null;

      var result = await CreateService(dbContext).RegisterAsync(
        request,
        CancellationToken.None);

      Assert.Equal(AuthFailure.Validation, result.Failure);
      Assert.Equal(
        ["Password confirmation is required."],
        result.Errors["confirmPassword"]);
      Assert.Equal(0, await dbContext.Users.CountAsync());
    }

    [Fact]
    public async Task RegisterAsync_WithDifferentPasswordConfirmation_ReturnsValidationError()
    {
      using var dbContext = TestDbContextFactory.Create();
      var request = ValidRequest();
      request.ConfirmPassword = "Different-pass-2026!";

      var result = await CreateService(dbContext).RegisterAsync(
        request,
        CancellationToken.None);

      Assert.Equal(AuthFailure.Validation, result.Failure);
      Assert.Equal(["Passwords do not match."], result.Errors["confirmPassword"]);
      Assert.Equal(0, await dbContext.Users.CountAsync());
    }

    [Fact]
    public async Task RegisterAsync_WithMatchingPasswordConfirmation_CreatesAccount()
    {
      using var dbContext = TestDbContextFactory.Create();

      var result = await CreateService(dbContext).RegisterAsync(
        ValidRequest(),
        CancellationToken.None);

      Assert.Equal(AuthFailure.None, result.Failure);
      var response = Assert.IsType<AuthResponseDto>(result.Response);
      var user = Assert.IsType<AuthUserDto>(response.User);
      Assert.Equal("new.user@example.com", user.Email);
      Assert.Equal("New", user.Profile?.FirstName);
      Assert.Equal(1, await dbContext.Users.CountAsync());
    }

    private static RegisterRequestDto ValidRequest()
    {
      return new RegisterRequestDto
      {
        Email = "new.user@example.com",
        Password = Password,
        ConfirmPassword = Password,
        FirstName = "New",
        LastName = "User"
      };
    }

    private static AuthService CreateService(ApplicationDbContext dbContext)
    {
      return new AuthService(
        dbContext,
        new PasswordHasher<User>(),
        Options.Create(new JwtOptions
        {
          Issuer = "bullymap-tests",
          Audience = "bullymap-tests",
          SigningKey = "bullymap-tests-signing-key-with-at-least-32-bytes",
          ExpirationMinutes = 60
        }));
    }
  }
}
