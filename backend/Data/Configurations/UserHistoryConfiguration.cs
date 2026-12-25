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
      });

      builder.HasKey(history => new { history.UserId, history.PlaceId });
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
