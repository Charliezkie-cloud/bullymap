using backend.Data;
using backend.DTOs.Profiles;
using backend.Models;
using backend.Services.Auth;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services.Profiles
{
  public class ProfileService
  {
    private readonly ApplicationDbContext _dbContext;
    private readonly IPasswordHasher<User> _passwordHasher;

    public ProfileService(
      ApplicationDbContext dbContext,
      IPasswordHasher<User> passwordHasher)
    {
      _dbContext = dbContext;
      _passwordHasher = passwordHasher;
    }

    public async Task<IReadOnlyList<ProfileResponseDto>> GetAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.Profiles
        .AsNoTracking()
        .Include(profile => profile.User)
        .Where(profile => profile.User.DeletedAt == null);
      if (!isAdmin)
      {
        query = query.Where(profile => profile.User.PublicId == requesterPublicId);
      }

      var profiles = await query
        .OrderBy(profile => profile.LastName)
        .ThenBy(profile => profile.FirstName)
        .ThenBy(profile => profile.User.PublicId)
        .ToListAsync(cancellationToken);

      return profiles.Select(profile => ToResponse(profile.User, profile)).ToList();
    }

    public async Task<ProfileResponseDto?> GetByPublicIdAsync(
      Guid userPublicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return null;
      }

      var profile = await _dbContext.Profiles
        .AsNoTracking()
        .Include(profile => profile.User)
        .FirstOrDefaultAsync(
          profile => profile.User.PublicId == userPublicId && profile.User.DeletedAt == null,
          cancellationToken);
      if (profile is null)
      {
        return null;
      }

      return ToResponse(profile.User, profile);
    }

    public async Task<ProfileResult> CreateAsync(
      Guid requesterPublicId,
      CreateProfileRequestDto request,
      CancellationToken cancellationToken)
    {
      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return ProfileResult.Unauthorized();
      }

      var errors = new Dictionary<string, string[]>();
      var email = AccountValidation.NormalizeEmail(request.Email, errors);
      var password = AccountValidation.ValidatePassword(request.Password, "password", errors);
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
        return ProfileResult.Validation(errors);
      }

      var emailExists = await _dbContext.Users.AnyAsync(
        user => user.Email == email && user.DeletedAt == null,
        cancellationToken);
      if (emailExists)
      {
        return ProfileResult.EmailAlreadyRegistered();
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
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        var emailWasRegistered = await _dbContext.Users.AnyAsync(
          existingUser => existingUser.Email == email && existingUser.DeletedAt == null,
          cancellationToken);
        if (emailWasRegistered)
        {
          return ProfileResult.EmailAlreadyRegistered();
        }

        throw;
      }

      return ProfileResult.Success(ToResponse(user, profile));
    }

    public async Task<ProfileResult> UpdateAsync(
      Guid userPublicId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdateProfileRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return ProfileResult.NotFound();
      }

      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return ProfileResult.Unauthorized();
      }

      var user = await _dbContext.Users
        .Include(user => user.Profile)
        .FirstOrDefaultAsync(
          user => user.PublicId == userPublicId && user.DeletedAt == null,
          cancellationToken);
      var profile = user?.Profile;
      if (user is null || profile is null)
      {
        return ProfileResult.NotFound();
      }

      var errors = new Dictionary<string, string[]>();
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

      string? email = null;
      if (request.Email is not null)
      {
        email = AccountValidation.NormalizeEmail(request.Email, errors);
      }

      if (errors.Count > 0)
      {
        return ProfileResult.Validation(errors);
      }

      var emailChanged = email is not null && email != user.Email;
      if (emailChanged)
      {
        var emailInUse = await _dbContext.Users.AnyAsync(
          existingUser => existingUser.Email == email &&
            existingUser.DeletedAt == null &&
            existingUser.Id != user.Id,
          cancellationToken);
        if (emailInUse)
        {
          return ProfileResult.EmailAlreadyRegistered();
        }
      }

      var now = DateTime.UtcNow;
      if (emailChanged)
      {
        user.Email = email!;
      }
      user.UpdatedAt = now;

      profile.FirstName = firstName ?? string.Empty;
      profile.MiddleName = middleName;
      profile.LastName = lastName ?? string.Empty;
      profile.Suffix = suffix;
      profile.BirthDate = request.BirthDate;
      profile.Phone = phone;
      profile.Location = location;
      profile.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return ProfileResult.ConcurrencyConflict();
      }
      catch (DbUpdateException exception) when (IsUniqueViolation(exception))
      {
        return ProfileResult.EmailAlreadyRegistered();
      }

      return ProfileResult.Success(ToResponse(user, profile));
    }

    public async Task<ProfileResult> UpdatePasswordAsync(
      Guid userPublicId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdatePasswordRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return ProfileResult.NotFound();
      }

      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return ProfileResult.Unauthorized();
      }

      var user = await _dbContext.Users
        .FirstOrDefaultAsync(
          user => user.PublicId == userPublicId && user.DeletedAt == null,
          cancellationToken);
      if (user is null)
      {
        return ProfileResult.NotFound();
      }

      var errors = new Dictionary<string, string[]>();
      var newPassword = AccountValidation.ValidatePassword(
        request.NewPassword,
        "newPassword",
        errors);
      AccountValidation.ValidatePasswordConfirmation(
        request.NewPassword,
        request.ConfirmPassword,
        errors);
      if (string.IsNullOrEmpty(request.CurrentPassword))
      {
        errors["currentPassword"] = ["Current password is required."];
      }

      if (errors.Count > 0)
      {
        return ProfileResult.Validation(errors);
      }

      var verification = _passwordHasher.VerifyHashedPassword(
        user,
        user.PasswordHash,
        request.CurrentPassword!);
      if (verification == PasswordVerificationResult.Failed)
      {
        errors["currentPassword"] = ["Current password is incorrect."];
        return ProfileResult.Validation(errors);
      }

      user.PasswordHash = _passwordHasher.HashPassword(user, newPassword);
      user.UpdatedAt = DateTime.UtcNow;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return ProfileResult.ConcurrencyConflict();
      }

      return ProfileResult.Success();
    }

    public async Task<ProfileResult> DeleteAsync(
      Guid userPublicId,
      Guid requesterPublicId,
      bool isAdmin,
      CancellationToken cancellationToken)
    {
      if (!isAdmin && userPublicId != requesterPublicId)
      {
        return ProfileResult.NotFound();
      }

      var caller = await FindActiveUserAsync(requesterPublicId, cancellationToken);
      if (caller is null)
      {
        return ProfileResult.Unauthorized();
      }

      var user = await _dbContext.Users
        .Include(user => user.Profile)
        .FirstOrDefaultAsync(
          user => user.PublicId == userPublicId && user.DeletedAt == null,
          cancellationToken);
      if (user?.Profile is null)
      {
        return ProfileResult.NotFound();
      }

      var now = DateTime.UtcNow;
      user.DeletedAt = now;
      user.UpdatedAt = now;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return ProfileResult.ConcurrencyConflict();
      }

      return ProfileResult.Success();
    }

    private async Task<User?> FindActiveUserAsync(
      Guid publicId,
      CancellationToken cancellationToken)
    {
      return await _dbContext.Users
        .AsNoTracking()
        .FirstOrDefaultAsync(
          user => user.PublicId == publicId && user.DeletedAt == null,
          cancellationToken);
    }

    private static ProfileResponseDto ToResponse(User user, Profile profile)
    {
      return new ProfileResponseDto
      {
        UserPublicId = user.PublicId,
        Email = user.Email,
        Role = user.Role.ToString(),
        FirstName = profile.FirstName,
        MiddleName = profile.MiddleName,
        LastName = profile.LastName,
        Suffix = profile.Suffix,
        BirthDate = profile.BirthDate,
        Phone = profile.Phone,
        Location = profile.Location,
        CreatedAt = DateTime.SpecifyKind(profile.CreatedAt, DateTimeKind.Utc),
        UpdatedAt = DateTime.SpecifyKind(profile.UpdatedAt, DateTimeKind.Utc)
      };
    }

    private static bool IsUniqueViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 2601 or 2627 };
    }
  }
}
