using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using backend.Data;
using backend.DTOs.Auth;
using backend.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;

namespace backend.Services.Auth
{
  public class AuthService
  {
    private const string BearerTokenType = "Bearer";

    private readonly ApplicationDbContext _dbContext;
    private readonly IPasswordHasher<User> _passwordHasher;
    private readonly JwtOptions _jwtOptions;

    public AuthService(
      ApplicationDbContext dbContext,
      IPasswordHasher<User> passwordHasher,
      IOptions<JwtOptions> jwtOptions)
    {
      _dbContext = dbContext;
      _passwordHasher = passwordHasher;
      _jwtOptions = jwtOptions.Value;
    }

    public async Task<AuthResult> RegisterAsync(
      RegisterRequestDto request,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var email = AccountValidation.NormalizeEmail(request.Email, errors);
      var password = AccountValidation.ValidatePassword(request.Password, "password", errors);
      AccountValidation.ValidatePasswordConfirmation(
        request.Password,
        request.ConfirmPassword,
        errors);
      var firstName = AccountValidation.NormalizeName(
        request.FirstName,
        "firstName",
        "First name",
        isRequired: true,
        errors);
      var middleName = AccountValidation.NormalizeName(
        request.MiddleName,
        "middleName",
        "Middle name",
        isRequired: false,
        errors);
      var lastName = AccountValidation.NormalizeName(
        request.LastName,
        "lastName",
        "Last name",
        isRequired: true,
        errors);
      var suffix = AccountValidation.NormalizeSuffix(request.Suffix, errors);
      var phone = AccountValidation.NormalizePhone(request.Phone, errors);
      var location = AccountValidation.NormalizeLocation(request.Location, errors);
      AccountValidation.ValidateBirthDate(request.BirthDate, errors);

      if (errors.Count > 0)
      {
        return AuthResult.Validation(errors);
      }

      var emailExists = await _dbContext.Users.AnyAsync(
        user => user.Email == email && user.DeletedAt == null,
        cancellationToken);
      if (emailExists)
      {
        return AuthResult.EmailAlreadyRegistered();
      }

      var now = DateTime.UtcNow;
      var user = new User
      {
        PublicId = Guid.CreateVersion7(),
        Email = email,
        Role = UserRole.Member,
        CreatedAt = now,
        UpdatedAt = now
      };
      user.PasswordHash = _passwordHasher.HashPassword(user, password);

      var profile = new Profile
      {
        User = user,
        FirstName = firstName ?? string.Empty,
        MiddleName = middleName,
        LastName = lastName ?? string.Empty,
        Suffix = suffix,
        BirthDate = request.BirthDate,
        Phone = phone,
        Location = location,
        CreatedAt = now,
        UpdatedAt = now
      };
      user.Profile = profile;
      _dbContext.Users.Add(user);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateException)
      {
        var emailWasRegistered = await _dbContext.Users.AnyAsync(
          existingUser => existingUser.Email == email && existingUser.DeletedAt == null,
          cancellationToken);
        if (emailWasRegistered)
        {
          return AuthResult.EmailAlreadyRegistered();
        }

        throw;
      }

      return AuthResult.Success(CreateAuthResponse(user, profile));
    }

    public async Task<AuthResult> LoginAsync(
      LoginRequestDto request,
      CancellationToken cancellationToken)
    {
      var email = request.Email?.Trim();
      var password = request.Password;

      if (string.IsNullOrEmpty(email) || string.IsNullOrEmpty(password))
      {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrEmpty(email))
        {
          errors["email"] = ["Email is required."];
        }
        if (string.IsNullOrEmpty(password))
        {
          errors["password"] = ["Password is required."];
        }

        return AuthResult.Validation(errors);
      }

      email = email.ToLowerInvariant();
      var user = await _dbContext.Users
        .Include(existingUser => existingUser.Profile)
        .SingleOrDefaultAsync(
          existingUser => existingUser.Email == email && existingUser.DeletedAt == null,
          cancellationToken);
      if (user is null)
      {
        return AuthResult.InvalidCredentials();
      }

      var verification = _passwordHasher.VerifyHashedPassword(user, user.PasswordHash, password);
      if (verification == PasswordVerificationResult.Failed)
      {
        return AuthResult.InvalidCredentials();
      }

      if (verification == PasswordVerificationResult.SuccessRehashNeeded)
      {
        user.PasswordHash = _passwordHasher.HashPassword(user, password);
        user.UpdatedAt = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);
      }

      return AuthResult.Success(CreateAuthResponse(user, user.Profile));
    }

    private AuthResponseDto CreateAuthResponse(User user, Profile? profile)
    {
      var now = DateTime.UtcNow;
      var expiresAt = now.AddMinutes(_jwtOptions.ExpirationMinutes);
      var signingKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtOptions.SigningKey));
      var credentials = new SigningCredentials(signingKey, SecurityAlgorithms.HmacSha256);
      var claims = new[]
      {
        new Claim(JwtRegisteredClaimNames.Sub, user.PublicId.ToString()),
        new Claim(JwtRegisteredClaimNames.Email, user.Email),
        new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
        new Claim("role", user.Role.ToString())
      };
      var token = new JwtSecurityToken(
        issuer: _jwtOptions.Issuer,
        audience: _jwtOptions.Audience,
        claims: claims,
        notBefore: now,
        expires: expiresAt,
        signingCredentials: credentials);

      return new AuthResponseDto
      {
        AccessToken = new JwtSecurityTokenHandler().WriteToken(token),
        TokenType = BearerTokenType,
        ExpiresAt = expiresAt,
        User = new AuthUserDto
        {
          Id = user.PublicId,
          Email = user.Email,
          Role = user.Role.ToString(),
          Profile = profile is null
            ? null
            : new AuthProfileDto
            {
              FirstName = profile.FirstName,
              MiddleName = profile.MiddleName,
              LastName = profile.LastName,
              Suffix = profile.Suffix,
              BirthDate = profile.BirthDate,
              Phone = profile.Phone,
              Location = profile.Location
            }
        }
      };
    }

  }
}
