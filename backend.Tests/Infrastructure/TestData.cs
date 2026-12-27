using backend.Data;
using backend.Models;
using Microsoft.AspNetCore.Identity;

namespace backend.Tests.Infrastructure
{
  public static class TestData
  {
    public static async Task<User> AddUserAsync(
      ApplicationDbContext dbContext,
      UserRole role = UserRole.Member,
      Guid? publicId = null)
    {
      var now = DateTime.UtcNow;
      var user = new User
      {
        PublicId = publicId ?? Guid.CreateVersion7(),
        Email = $"{Guid.NewGuid():N}@example.com",
        PasswordHash = "test-password-hash",
        Role = role,
        CreatedAt = now,
        UpdatedAt = now
      };

      dbContext.Users.Add(user);
      await dbContext.SaveChangesAsync();
      return user;
    }

    public static async Task<User> AddUserWithProfileAsync(
      ApplicationDbContext dbContext,
      string? email = null,
      string password = "Example-pass-2026!",
      UserRole role = UserRole.Member,
      Guid? publicId = null)
    {
      var now = DateTime.UtcNow;
      var user = new User
      {
        PublicId = publicId ?? Guid.CreateVersion7(),
        Email = email ?? $"{Guid.NewGuid():N}@example.com",
        Role = role,
        CreatedAt = now,
        UpdatedAt = now
      };
      user.PasswordHash = new PasswordHasher<User>().HashPassword(user, password);
      user.Profile = new Profile
      {
        FirstName = "Test",
        MiddleName = "Profile",
        LastName = "User",
        BirthDate = new DateOnly(1998, 5, 20),
        Phone = "+639171234567",
        Location = "Cebu City",
        CreatedAt = now,
        UpdatedAt = now
      };

      dbContext.Users.Add(user);
      await dbContext.SaveChangesAsync();
      return user;
    }

    public static async Task<Category> AddCategoryAsync(
      ApplicationDbContext dbContext,
      string code = "CAFE")
    {
      var now = DateTime.UtcNow;
      var category = new Category
      {
        Code = code,
        Name = "Cafe",
        SortOrder = 0,
        IsActive = true,
        CreatedAt = now,
        UpdatedAt = now
      };

      dbContext.Categories.Add(category);
      await dbContext.SaveChangesAsync();
      return category;
    }

    public static async Task<Place> AddPlaceAsync(
      ApplicationDbContext dbContext,
      Category category,
      Guid? publicId = null,
      string? logoKey = null,
      long? ownerUserId = null)
    {
      var now = DateTime.UtcNow;
      var place = new Place
      {
        PublicId = publicId ?? Guid.CreateVersion7(),
        OwnerUserId = ownerUserId,
        CategoryId = category.Id,
        Name = "Test Place",
        Latitude = 10.3157m,
        Longitude = 123.8854m,
        LogoKey = logoKey,
        CreatedAt = now,
        UpdatedAt = now
      };

      dbContext.Places.Add(place);
      await dbContext.SaveChangesAsync();
      return place;
    }

    public static async Task<PlaceSubmission> AddSubmissionAsync(
      ApplicationDbContext dbContext,
      User submitter,
      Category category,
      Place? targetPlace = null,
      string? logoKey = null,
      bool isNewListing = true,
      PlaceSubmissionStatus status = PlaceSubmissionStatus.Pending,
      User? reviewer = null)
    {
      if (targetPlace is not null)
      {
        isNewListing = false;
      }

      var now = DateTime.UtcNow;
      var submission = new PlaceSubmission
      {
        PublicId = Guid.CreateVersion7(),
        PlaceId = targetPlace?.Id,
        IsNewListing = isNewListing,
        SubmittedByUserId = submitter.Id,
        ReviewedByUserId = reviewer?.Id,
        CategoryId = category.Id,
        Name = "Test Submission",
        Latitude = 10.3157m,
        Longitude = 123.8854m,
        LogoKey = logoKey,
        Status = status,
        ReviewedAt = status == PlaceSubmissionStatus.Pending ? null : now,
        RejectionReason = status == PlaceSubmissionStatus.Rejected ? "Not accepted." : null,
        CreatedAt = now,
        UpdatedAt = now
      };

      dbContext.PlaceSubmissions.Add(submission);
      await dbContext.SaveChangesAsync();
      return submission;
    }
  }
}
