using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class UserPlaceViewConfiguration : IEntityTypeConfiguration<UserPlaceView>
  {
    public void Configure(EntityTypeBuilder<UserPlaceView> builder)
    {
      builder.ToTable("UserPlaceViews", table =>
      {
        table.HasCheckConstraint("CK_UserPlaceViews_ViewCount", "[ViewCount] >= 1");
      });

      builder.HasKey(view => new { view.UserId, view.PlaceId });
      builder.Property(view => view.UserId).ValueGeneratedNever();
      builder.Property(view => view.PlaceId).ValueGeneratedNever();

      builder.HasOne(view => view.User)
        .WithMany(user => user.PlaceViews)
        .HasForeignKey(view => view.UserId)
        .OnDelete(DeleteBehavior.Cascade);
      builder.HasOne(view => view.Place)
        .WithMany(place => place.PlaceViews)
        .HasForeignKey(view => view.PlaceId)
        .OnDelete(DeleteBehavior.NoAction);

      builder.HasIndex(view => new { view.UserId, view.LastViewedAt })
        .IsDescending(false, true)
        .HasDatabaseName("IX_UserPlaceViews_User_LastViewed");
      builder.HasIndex(view => view.PlaceId)
        .HasDatabaseName("IX_UserPlaceViews_PlaceId");

      builder.Property(view => view.FirstViewedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(view => view.LastViewedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(view => view.ViewCount).HasDefaultValue(1);
      builder.Property(view => view.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(view => view.DeletedAt).HasColumnType("datetime2(3)");

      builder.Property(view => view.RowVersion).IsRowVersion();
    }
  }
}
