using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace backend.Data.Configurations
{
  public class PlaceSubmissionConfiguration : IEntityTypeConfiguration<PlaceSubmission>
  {
    private static readonly ValueConverter<PlaceSubmissionStatus, string> StatusConverter = new(
      status => status.ToString().ToUpperInvariant(),
      value => Enum.Parse<PlaceSubmissionStatus>(value, ignoreCase: true));

    public void Configure(EntityTypeBuilder<PlaceSubmission> builder)
    {
      builder.ToTable("PlaceSubmissions", table =>
      {
        table.HasCheckConstraint("CK_PlaceSubmissions_Latitude", "[Latitude] BETWEEN -90 AND 90");
        table.HasCheckConstraint("CK_PlaceSubmissions_Longitude", "[Longitude] BETWEEN -180 AND 180");
        table.HasCheckConstraint("CK_PlaceSubmissions_Status", "[Status] IN ('PENDING', 'APPROVED', 'REJECTED')");
        table.HasCheckConstraint(
          "CK_PlaceSubmissions_ReviewState",
          "([Status] = 'PENDING' AND [ReviewedByUserId] IS NULL AND [ReviewedAt] IS NULL AND [RejectionReason] IS NULL) OR " +
          "([Status] = 'APPROVED' AND [ReviewedByUserId] IS NOT NULL AND [ReviewedAt] IS NOT NULL AND [RejectionReason] IS NULL) OR " +
          "([Status] = 'REJECTED' AND [ReviewedByUserId] IS NOT NULL AND [ReviewedAt] IS NOT NULL AND " +
          "LEN(LTRIM(RTRIM([RejectionReason]))) > 0)");
      });

      builder.HasKey(submission => submission.Id);
      builder.Property(submission => submission.Id).UseIdentityColumn();

      builder.Property(submission => submission.PublicId).IsRequired();
      builder.HasIndex(submission => submission.PublicId)
        .IsUnique()
        .HasDatabaseName("UX_PlaceSubmissions_PublicId");

      builder.HasOne(submission => submission.Place)
        .WithMany(place => place.PlaceSubmissions)
        .HasForeignKey(submission => submission.PlaceId)
        .OnDelete(DeleteBehavior.NoAction);
      builder.HasIndex(submission => submission.PlaceId, "IX_PlaceSubmissions_PlaceId");

      builder.HasOne(submission => submission.SubmittedByUser)
        .WithMany(user => user.SubmittedPlaceSubmissions)
        .HasForeignKey(submission => submission.SubmittedByUserId)
        .OnDelete(DeleteBehavior.NoAction);
      builder.HasIndex(submission => submission.SubmittedByUserId)
        .HasDatabaseName("IX_PlaceSubmissions_SubmittedByUserId");

      builder.HasOne(submission => submission.ReviewedByUser)
        .WithMany(user => user.ReviewedPlaceSubmissions)
        .HasForeignKey(submission => submission.ReviewedByUserId)
        .OnDelete(DeleteBehavior.NoAction);

      builder.HasOne(submission => submission.Category)
        .WithMany(category => category.PlaceSubmissions)
        .HasForeignKey(submission => submission.CategoryId)
        .OnDelete(DeleteBehavior.NoAction);
      builder.HasIndex(submission => submission.CategoryId)
        .HasDatabaseName("IX_PlaceSubmissions_CategoryId");

      builder.HasIndex(submission => new { submission.Status, submission.CreatedAt })
        .HasDatabaseName("IX_PlaceSubmissions_ReviewQueue");
      builder.HasIndex(submission => submission.PlaceId, "UX_PlaceSubmissions_PendingPerPlace")
        .IsUnique()
        .HasFilter("[Status] = 'PENDING' AND [PlaceId] IS NOT NULL");

      builder.Property(submission => submission.Name)
        .HasMaxLength(100)
        .IsRequired();
      builder.Property(submission => submission.Latitude).HasColumnType("decimal(9,6)");
      builder.Property(submission => submission.Longitude).HasColumnType("decimal(9,6)");
      builder.Property(submission => submission.LogoKey)
        .HasMaxLength(255)
        .IsUnicode(false);
      builder.Property(submission => submission.Address).HasMaxLength(255);
      builder.Property(submission => submission.Phone)
        .HasMaxLength(20)
        .IsUnicode(false);
      builder.Property(submission => submission.Email).HasMaxLength(254);

      builder.Property(submission => submission.Status)
        .HasConversion(StatusConverter)
        .HasColumnType("nvarchar(20)")
        .HasDefaultValueSql("'PENDING'")
        .HasSentinel((PlaceSubmissionStatus)(-1))
        .IsRequired();

      builder.Property(submission => submission.ReviewedAt).HasColumnType("datetime2(3)");
      builder.Property(submission => submission.IsNewListing)
        .HasDefaultValue(false)
        .IsRequired();
      builder.Property(submission => submission.RejectionReason).HasMaxLength(1000);

      builder.Property(submission => submission.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(submission => submission.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");

      builder.Property(submission => submission.RowVersion).IsRowVersion();
    }
  }
}
