using backend.Data;
using backend.DTOs.Profiles;
using backend.Models;
using backend.Services.Profiles;
using backend.Tests.Infrastructure;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace backend.Tests.Services
{
  public class ProfileServiceTests
  {
    private const string OriginalPassword = "Example-pass-2026!";
    private const string NewPassword = "New-Example-pass-2026!";

    [Fact]
    public async Task GetAsync_AsMember_ReturnsOnlyOwnProfile()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var profiles = await service.GetAsync(
        member.PublicId,
        false,
        CancellationToken.None);

      var profile = Assert.Single(profiles);
      Assert.Equal(member.PublicId, profile.UserPublicId);
    }

    [Fact]
    public async Task GetAsync_AsAdmin_ReturnsActiveProfiles()
    {
      using var dbContext = TestDbContextFactory.Create();
      var admin = await TestData.AddUserWithProfileAsync(dbContext, role: UserRole.Admin);
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var deleted = await TestData.AddUserWithProfileAsync(dbContext);
      deleted.DeletedAt = DateTime.UtcNow;
      await dbContext.SaveChangesAsync();
      var service = CreateService(dbContext);

      var profiles = await service.GetAsync(
        admin.PublicId,
        true,
        CancellationToken.None);

      Assert.Contains(profiles, profile => profile.UserPublicId == admin.PublicId);
      Assert.Contains(profiles, profile => profile.UserPublicId == member.PublicId);
      Assert.DoesNotContain(profiles, profile => profile.UserPublicId == deleted.PublicId);
    }

    [Fact]
    public async Task GetByPublicIdAsync_AsMember_WhenTargetIsAnotherUser_ReturnsNull()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var other = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var ownProfile = await service.GetByPublicIdAsync(
        member.PublicId,
        member.PublicId,
        false,
        CancellationToken.None);
      var otherProfile = await service.GetByPublicIdAsync(
        other.PublicId,
        member.PublicId,
        false,
        CancellationToken.None);

      Assert.NotNull(ownProfile);
      Assert.Null(otherProfile);
    }

    [Fact]
    public async Task CreateAsync_AsAdmin_CreatesMemberAccountAndProfile()
    {
      using var dbContext = TestDbContextFactory.Create();
      var admin = await TestData.AddUserWithProfileAsync(dbContext, role: UserRole.Admin);
      var service = CreateService(dbContext);

      var result = await service.CreateAsync(
        admin.PublicId,
        new CreateProfileRequestDto
        {
          Email = "New.User@Example.com",
          Password = OriginalPassword,
          FirstName = "New",
          MiddleName = "Member",
          LastName = "User",
          Suffix = "Jr.",
          BirthDate = new DateOnly(2000, 1, 1),
          Phone = "+639171234567",
          Location = "Cebu City"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var response = Assert.IsType<ProfileResponseDto>(result.Profile);
      Assert.Equal("new.user@example.com", response.Email);
      Assert.Equal(nameof(UserRole.Member), response.Role);

      var saved = await dbContext.Users
        .Include(user => user.Profile)
        .SingleAsync(user => user.PublicId == response.UserPublicId);
      Assert.Equal("new.user@example.com", saved.Email);
      Assert.Equal(UserRole.Member, saved.Role);
      Assert.NotNull(saved.Profile);
      Assert.Equal("New", saved.Profile.FirstName);
      Assert.Equal(
        PasswordVerificationResult.Success,
        NormalizeVerification(
          new PasswordHasher<User>().VerifyHashedPassword(
            saved,
            saved.PasswordHash,
            OriginalPassword)));
    }

    [Fact]
    public async Task CreateAsync_WithDuplicateEmail_ReturnsEmailAlreadyRegistered()
    {
      using var dbContext = TestDbContextFactory.Create();
      var admin = await TestData.AddUserWithProfileAsync(dbContext, role: UserRole.Admin);
      var existing = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.CreateAsync(
        admin.PublicId,
        new CreateProfileRequestDto
        {
          Email = existing.Email,
          Password = OriginalPassword,
          FirstName = "Duplicate",
          LastName = "User"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.EmailAlreadyRegistered, result.Failure);
      Assert.Equal(2, await dbContext.Users.CountAsync());
    }

    [Fact]
    public async Task UpdateAsync_AsMember_UpdatesProfileAndEmail()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "member@example.com");
      var service = CreateService(dbContext);

      var result = await service.UpdateAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdateProfileRequestDto
        {
          FirstName = "Updated",
          MiddleName = null,
          LastName = "Member",
          Suffix = "Sr.",
          BirthDate = null,
          Phone = null,
          Location = "Manila",
          Email = "Updated.Member@Example.com"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var response = Assert.IsType<ProfileResponseDto>(result.Profile);
      Assert.Equal("updated.member@example.com", response.Email);
      Assert.Equal("Updated", response.FirstName);
      Assert.Null(response.MiddleName);
      Assert.Equal("Manila", response.Location);

      var saved = await dbContext.Users
        .Include(user => user.Profile)
        .SingleAsync(user => user.Id == member.Id);
      Assert.Equal("updated.member@example.com", saved.Email);
      Assert.NotNull(saved.Profile);
      Assert.Equal("Updated", saved.Profile.FirstName);
      Assert.Null(saved.Profile.MiddleName);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdateAsync_WithoutEmail_PreservesCredentials()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "member@example.com");
      var service = CreateService(dbContext);

      var result = await service.UpdateAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdateProfileRequestDto
        {
          FirstName = "Updated",
          LastName = "Member"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var saved = await dbContext.Users
        .Include(user => user.Profile)
        .SingleAsync(user => user.Id == member.Id);
      Assert.Equal("member@example.com", saved.Email);
      Assert.NotNull(saved.Profile);
      Assert.Equal("Updated", saved.Profile.FirstName);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_AsMember_WithIncorrectCurrentPassword_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "member@example.com");
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          NewPassword = NewPassword,
          ConfirmPassword = NewPassword,
          CurrentPassword = "Wrong-password-2026!"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("currentPassword", result.Errors.Keys);
      var saved = await dbContext.Users
        .Include(user => user.Profile)
        .SingleAsync(user => user.Id == member.Id);
      Assert.Equal("Test", saved.Profile!.FirstName);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_AsMember_WithMissingCurrentPassword_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          NewPassword = NewPassword,
          ConfirmPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("currentPassword", result.Errors.Keys);
    }

    [Fact]
    public async Task UpdateAsync_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var other = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "other@example.com");
      var service = CreateService(dbContext);

      var result = await service.UpdateAsync(
        other.PublicId,
        member.PublicId,
        false,
        new UpdateProfileRequestDto
        {
          FirstName = "Hijacked",
          LastName = "User",
          Email = "hijacked@example.com"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.NotFound, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == other.Id);
      Assert.Equal("other@example.com", saved.Email);
    }

    [Fact]
    public async Task UpdatePasswordAsync_AsMember_ChangesPassword()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          CurrentPassword = OriginalPassword,
          NewPassword = NewPassword,
          ConfirmPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      var hasher = new PasswordHasher<User>();
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        hasher.VerifyHashedPassword(saved, saved.PasswordHash, NewPassword));
      Assert.Equal(
        PasswordVerificationResult.Failed,
        hasher.VerifyHashedPassword(saved, saved.PasswordHash, OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_WithMissingNewPassword_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          CurrentPassword = OriginalPassword,
          ConfirmPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("newPassword", result.Errors.Keys);
    }

    [Fact]
    public async Task UpdatePasswordAsync_WithMissingConfirmation_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          CurrentPassword = OriginalPassword,
          NewPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("confirmPassword", result.Errors.Keys);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_WithMismatchedConfirmation_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          CurrentPassword = OriginalPassword,
          NewPassword = NewPassword,
          ConfirmPassword = "Different-pass-2026!"
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("confirmPassword", result.Errors.Keys);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_AsAdmin_WithoutCurrentPassword_ReturnsValidation()
    {
      using var dbContext = TestDbContextFactory.Create();
      var admin = await TestData.AddUserWithProfileAsync(dbContext, role: UserRole.Admin);
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        member.PublicId,
        admin.PublicId,
        true,
        new UpdatePasswordRequestDto
        {
          NewPassword = NewPassword,
          ConfirmPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.Validation, result.Failure);
      Assert.Contains("currentPassword", result.Errors.Keys);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdatePasswordAsync_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var other = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.UpdatePasswordAsync(
        other.PublicId,
        member.PublicId,
        false,
        new UpdatePasswordRequestDto
        {
          CurrentPassword = OriginalPassword,
          NewPassword = NewPassword,
          ConfirmPassword = NewPassword
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.NotFound, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == other.Id);
      Assert.NotEqual(
        PasswordVerificationResult.Failed,
        new PasswordHasher<User>().VerifyHashedPassword(
          saved,
          saved.PasswordHash,
          OriginalPassword));
    }

    [Fact]
    public async Task UpdateAsync_WithEmailUsedByAnotherAccount_ReturnsEmailAlreadyRegistered()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "member@example.com");
      var other = await TestData.AddUserWithProfileAsync(
        dbContext,
        email: "other@example.com");
      var service = CreateService(dbContext);

      var result = await service.UpdateAsync(
        member.PublicId,
        member.PublicId,
        false,
        new UpdateProfileRequestDto
        {
          FirstName = "Test",
          LastName = "User",
          Email = other.Email
        },
        CancellationToken.None);

      Assert.Equal(ProfileFailure.EmailAlreadyRegistered, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.Equal("member@example.com", saved.Email);
    }

    [Fact]
    public async Task DeleteAsync_AsMember_WhenTargetIsAnotherUser_ReturnsNotFound()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var other = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.DeleteAsync(
        other.PublicId,
        member.PublicId,
        false,
        CancellationToken.None);

      Assert.Equal(ProfileFailure.NotFound, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == other.Id);
      Assert.Null(saved.DeletedAt);
    }

    [Fact]
    public async Task DeleteAsync_AsMember_OwnAccountSoftDeletesAndHidesProfile()
    {
      using var dbContext = TestDbContextFactory.Create();
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.DeleteAsync(
        member.PublicId,
        member.PublicId,
        false,
        CancellationToken.None);
      var profile = await service.GetByPublicIdAsync(
        member.PublicId,
        member.PublicId,
        false,
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.NotNull(saved.DeletedAt);
      Assert.Null(profile);
    }

    [Fact]
    public async Task DeleteAsync_AsAdmin_DeletesAnotherAccount()
    {
      using var dbContext = TestDbContextFactory.Create();
      var admin = await TestData.AddUserWithProfileAsync(dbContext, role: UserRole.Admin);
      var member = await TestData.AddUserWithProfileAsync(dbContext);
      var service = CreateService(dbContext);

      var result = await service.DeleteAsync(
        member.PublicId,
        admin.PublicId,
        true,
        CancellationToken.None);

      Assert.Equal(ProfileFailure.None, result.Failure);
      var saved = await dbContext.Users.SingleAsync(user => user.Id == member.Id);
      Assert.NotNull(saved.DeletedAt);
    }

    private static ProfileService CreateService(ApplicationDbContext dbContext)
    {
      return new ProfileService(dbContext, new PasswordHasher<User>());
    }

    private static PasswordVerificationResult NormalizeVerification(
      PasswordVerificationResult verification)
    {
      return verification == PasswordVerificationResult.SuccessRehashNeeded
        ? PasswordVerificationResult.Success
        : verification;
    }
  }
}
