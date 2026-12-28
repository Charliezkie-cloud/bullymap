using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class UserFavoriteConfiguration : IEntityTypeConfiguration<UserFavorite>
  {
    public void Configure(EntityTypeBuilder<UserFavorite> builder)
    {
      builder.ToTable("UserFavorites", table =>
      {
        table.HasCheckConstraint(
          "CK_UserFavorites_LocationTarget",
          "([PlaceId] IS NOT NULL AND [MapboxId] IS NULL) OR " +
          "([PlaceId] IS NULL AND [MapboxId] IS NOT NULL AND LEN(LTRIM(RTRIM([MapboxId]))) > 0)");
        table.HasCheckConstraint(
          "CK_UserFavorites_Snapshot",
          "([PlaceId] IS NOT NULL AND [Name] IS NULL AND [Address] IS NULL AND " +
          "[Latitude] IS NULL AND [Longitude] IS NULL) OR " +
          "([PlaceId] IS NULL AND [Name] IS NOT NULL AND LEN(LTRIM(RTRIM([Name]))) > 0 AND " +
          "[Latitude] IS NOT NULL AND [Longitude] IS NOT NULL)");
        table.HasCheckConstraint(
          "CK_UserFavorites_Latitude",
          "[Latitude] IS NULL OR ([Latitude] BETWEEN -90 AND 90)");
        table.HasCheckConstraint(
          "CK_UserFavorites_Longitude",
          "[Longitude] IS NULL OR ([Longitude] BETWEEN -180 AND 180)");
      });

      builder.HasKey(favorite => favorite.Id);
      builder.Property(favorite => favorite.Id).UseIdentityColumn();

      builder.Property(favorite => favorite.UserId).ValueGeneratedNever();
      builder.Property(favorite => favorite.PlaceId).ValueGeneratedNever();

      builder.HasOne(favorite => favorite.User)
        .WithMany(user => user.Favorites)
        .HasForeignKey(favorite => favorite.UserId)
        .OnDelete(DeleteBehavior.Cascade);
      builder.HasOne(favorite => favorite.Place)
        .WithMany(place => place.Favorites)
        .HasForeignKey(favorite => favorite.PlaceId)
        .OnDelete(DeleteBehavior.NoAction);

      builder.HasIndex(favorite => new { favorite.UserId, favorite.PlaceId })
        .IsUnique()
        .HasFilter("[PlaceId] IS NOT NULL")
        .HasDatabaseName("UX_UserFavorites_User_Place");
      builder.HasIndex(favorite => new { favorite.UserId, favorite.MapboxId })
        .IsUnique()
        .HasFilter("[MapboxId] IS NOT NULL")
        .HasDatabaseName("UX_UserFavorites_User_Mapbox");

      builder.Property(favorite => favorite.MapboxId)
        .HasMaxLength(255)
        .UseCollation("Latin1_General_100_CS_AS");
      builder.Property(favorite => favorite.Name).HasMaxLength(100);
      builder.Property(favorite => favorite.Address).HasMaxLength(255);
      builder.Property(favorite => favorite.Latitude).HasColumnType("decimal(9,6)");
      builder.Property(favorite => favorite.Longitude).HasColumnType("decimal(9,6)");

      builder.HasIndex(favorite => new { favorite.UserId, favorite.CreatedAt })
        .IsDescending(false, true)
        .HasDatabaseName("IX_UserFavorites_User_Created");
      builder.HasIndex(favorite => favorite.PlaceId)
        .HasDatabaseName("IX_UserFavorites_PlaceId");

      builder.Property(favorite => favorite.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(favorite => favorite.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(favorite => favorite.DeletedAt).HasColumnType("datetime2(3)");

      builder.Property(favorite => favorite.RowVersion).IsRowVersion();
    }
  }
}
