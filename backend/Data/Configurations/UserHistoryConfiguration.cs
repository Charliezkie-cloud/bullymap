using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class UserHistoryConfiguration : IEntityTypeConfiguration<UserHistory>
  {
    public void Configure(EntityTypeBuilder<UserHistory> builder)
    {
      builder.ToTable("UserHistories", table =>
      {
        table.HasCheckConstraint("CK_UserHistories_ViewCount", "[ViewCount] >= 1");
        table.HasCheckConstraint(
          "CK_UserHistories_LocationTarget",
          "([PlaceId] IS NOT NULL AND [MapboxId] IS NULL) OR " +
          "([PlaceId] IS NULL AND [MapboxId] IS NOT NULL AND LEN(LTRIM(RTRIM([MapboxId]))) > 0)");
        table.HasCheckConstraint(
          "CK_UserHistories_Snapshot",
          "([PlaceId] IS NOT NULL AND [Name] IS NULL AND [Address] IS NULL AND " +
          "[Latitude] IS NULL AND [Longitude] IS NULL) OR " +
          "([PlaceId] IS NULL AND [Name] IS NOT NULL AND LEN(LTRIM(RTRIM([Name]))) > 0 AND " +
          "[Latitude] IS NOT NULL AND [Longitude] IS NOT NULL)");
        table.HasCheckConstraint(
          "CK_UserHistories_Latitude",
          "[Latitude] IS NULL OR ([Latitude] BETWEEN -90 AND 90)");
        table.HasCheckConstraint(
          "CK_UserHistories_Longitude",
          "[Longitude] IS NULL OR ([Longitude] BETWEEN -180 AND 180)");
      });

      builder.HasKey(history => history.Id);
      builder.Property(history => history.Id).UseIdentityColumn();

      builder.Property(history => history.UserId).ValueGeneratedNever();
      builder.Property(history => history.PlaceId).ValueGeneratedNever();

      builder.HasOne(history => history.User)
        .WithMany(user => user.Histories)
        .HasForeignKey(history => history.UserId)
        .OnDelete(DeleteBehavior.Cascade);
      builder.HasOne(history => history.Place)
        .WithMany(place => place.Histories)
        .HasForeignKey(history => history.PlaceId)
        .OnDelete(DeleteBehavior.NoAction);

      builder.HasIndex(history => new { history.UserId, history.PlaceId })
        .IsUnique()
        .HasFilter("[PlaceId] IS NOT NULL")
        .HasDatabaseName("UX_UserHistories_User_Place");
      builder.HasIndex(history => new { history.UserId, history.MapboxId })
        .IsUnique()
        .HasFilter("[MapboxId] IS NOT NULL")
        .HasDatabaseName("UX_UserHistories_User_Mapbox");

      builder.Property(history => history.MapboxId)
        .HasMaxLength(255)
        .UseCollation("Latin1_General_100_CS_AS");
      builder.Property(history => history.Name).HasMaxLength(100);
      builder.Property(history => history.Address).HasMaxLength(255);
      builder.Property(history => history.Latitude).HasColumnType("decimal(9,6)");
      builder.Property(history => history.Longitude).HasColumnType("decimal(9,6)");

      builder.HasIndex(history => new { history.UserId, history.LastViewedAt })
        .IsDescending(false, true)
        .HasDatabaseName("IX_UserHistories_User_LastViewed");
      builder.HasIndex(history => history.PlaceId)
        .HasDatabaseName("IX_UserHistories_PlaceId");

      builder.Property(history => history.FirstViewedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(history => history.LastViewedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(history => history.ViewCount).HasDefaultValue(1);
      builder.Property(history => history.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(history => history.DeletedAt).HasColumnType("datetime2(3)");

      builder.Property(history => history.RowVersion).IsRowVersion();
    }
  }
}
