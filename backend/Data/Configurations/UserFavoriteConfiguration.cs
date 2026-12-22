using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class UserFavoriteConfiguration : IEntityTypeConfiguration<UserFavorite>
  {
    public void Configure(EntityTypeBuilder<UserFavorite> builder)
    {
      builder.ToTable("UserFavorites");

      builder.HasKey(favorite => new { favorite.UserId, favorite.PlaceId });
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
