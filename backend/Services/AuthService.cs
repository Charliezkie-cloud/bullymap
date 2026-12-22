using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using System.Text.RegularExpressions;
using backend.Data;
using backend.DTOs.Auth;
using backend.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;

namespace backend.Services
{
  public class AuthService
  {
    private const int NameMaxLength = 100;
    private const int EmailMaxLength = 254;
    private const int EmailLocalPartMaxLength = 64;
    private const int EmailDomainMaxLength = 253;
    private const int PasswordMinLength = 8;
    private const int PasswordMaxLength = 128;
    private const int LocationMaxLength = 255;
    private const string BearerTokenType = "Bearer";

    private static readonly DateOnly MinimumBirthDate = new(1900, 1, 1);
    private static readonly string[] SuffixOptions = ["Jr.", "Sr.", "II", "III", "IV", "V"];

    private static readonly Regex NamePattern = new(
      @"\A[\p{L}\p{M} '.\-]+\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex NameLetterPattern = new(
      @"\p{L}",
      RegexOptions.CultureInvariant);

    private static readonly Regex EmailPattern = new(
      @"\A[A-Za-z0-9_%+\-]+(?:\.[A-Za-z0-9_%+\-]+)*@(?:[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex PhonePattern = new(
      @"\A\+[1-9][0-9]{1,14}\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex LocationPattern = new(
      @"\A[\p{L}\p{M}\p{Nd} .,'/#-]+\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex LocationValuePattern = new(
      @"[\p{L}\p{Nd}]",
      RegexOptions.CultureInvariant);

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
      var email = NormalizeEmail(request.Email, errors);
      var password = ValidatePassword(request.Password, errors);
      var firstName = NormalizeName(
        request.FirstName,
        "firstName",
        "First name",
        isRequired: true,
        errors);
      var middleName = NormalizeName(
        request.MiddleName,
        "middleName",
        "Middle name",
        isRequired: false,
        errors);
      var lastName = NormalizeName(
        request.LastName,
        "lastName",
        "Last name",
        isRequired: true,
        errors);
      var suffix = NormalizeSuffix(request.Suffix, errors);
      var phone = NormalizePhone(request.Phone, errors);
      var location = NormalizeLocation(request.Location, errors);
      ValidateBirthDate(request.BirthDate, errors);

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

    private static string NormalizeEmail(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var email = value?.Trim();
      if (string.IsNullOrEmpty(email))
      {
        SetError(errors, "email", "Email is required.");
        return string.Empty;
      }

      email = email.ToLowerInvariant();
      if (email.Length > EmailMaxLength)
      {
        SetError(errors, "email", "Email is too long.");
        return email;
      }

      if (!EmailPattern.IsMatch(email))
      {
        SetError(errors, "email", "Enter a valid email address.");
        return email;
      }

      var separatorIndex = email.LastIndexOf('@');
      var localPartLength = separatorIndex;
      var domainLength = email.Length - separatorIndex - 1;
      if (localPartLength > EmailLocalPartMaxLength || domainLength > EmailDomainMaxLength)
      {
        SetError(errors, "email", "Enter a valid email address.");
      }

      return email;
    }

    private static string ValidatePassword(
      string? password,
      IDictionary<string, string[]> errors)
    {
      if (string.IsNullOrEmpty(password))
      {
        SetError(errors, "password", "Password is required.");
        return string.Empty;
      }

      if (string.IsNullOrWhiteSpace(password))
      {
        SetError(errors, "password", "Password cannot contain only whitespace.");
        return password;
      }

      if (password.Length < PasswordMinLength)
      {
        SetError(errors, "password", $"Password must be at least {PasswordMinLength} characters.");
        return password;
      }

      if (password.Length > PasswordMaxLength)
      {
        SetError(errors, "password", $"Password must be at most {PasswordMaxLength} characters.");
      }

      return password;
    }

    private static string? NormalizeName(
      string? value,
      string field,
      string label,
      bool isRequired,
      IDictionary<string, string[]> errors)
    {
      var name = value?.Trim();
      if (string.IsNullOrEmpty(name))
      {
        if (isRequired)
        {
          SetError(errors, field, $"{label} is required.");
        }

        return null;
      }

      name = name.Normalize(NormalizationForm.FormC);
      if (name.Length > NameMaxLength)
      {
        SetError(errors, field, $"{label} must be at most {NameMaxLength} characters.");
        return name;
      }

      if (!NamePattern.IsMatch(name) || !NameLetterPattern.IsMatch(name))
      {
        SetError(
          errors,
          field,
          $"{label} can contain only letters, spaces, apostrophes, hyphens, and periods.");
      }

      return name;
    }

    private static string? NormalizeSuffix(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var suffix = value?.Trim();
      if (string.IsNullOrEmpty(suffix))
      {
        return null;
      }

      var standardSuffix = SuffixOptions.FirstOrDefault(
        option => string.Equals(option, suffix, StringComparison.OrdinalIgnoreCase));
      if (standardSuffix is null)
      {
        SetError(errors, "suffix", "Suffix must be Jr., Sr., II, III, IV, or V.");
        return null;
      }

      return standardSuffix;
    }

    private static string? NormalizePhone(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var phone = value?.Trim();
      if (string.IsNullOrEmpty(phone))
      {
        return null;
      }

      if (!PhonePattern.IsMatch(phone))
      {
        SetError(errors, "phone", "Phone must be a valid E.164 number.");
      }

      return phone;
    }

    private static string? NormalizeLocation(
      string? value,
      IDictionary<string, string[]> errors)
    {
      var location = value?.Trim();
      if (string.IsNullOrEmpty(location))
      {
        return null;
      }

      location = location.Normalize(NormalizationForm.FormC);
      if (location.Length > LocationMaxLength)
      {
        SetError(errors, "location", $"Location must be at most {LocationMaxLength} characters.");
        return location;
      }

      if (!LocationPattern.IsMatch(location) || !LocationValuePattern.IsMatch(location))
      {
        SetError(
          errors,
          "location",
          "Location can contain only letters, numbers, spaces, commas, periods, apostrophes, hyphens, slashes, and #.");
      }

      return location;
    }

    private static void ValidateBirthDate(
      DateOnly? birthDate,
      IDictionary<string, string[]> errors)
    {
      if (birthDate is null)
      {
        return;
      }

      var today = DateOnly.FromDateTime(DateTime.UtcNow);
      if (birthDate < MinimumBirthDate || birthDate > today)
      {
        SetError(errors, "birthDate", "Birth date must be between 1900-01-01 and today.");
      }
    }

    private static void SetError(
      IDictionary<string, string[]> errors,
      string field,
      string message)
    {
      errors[field] = [message];
    }
  }
}
