using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class PlaceConfiguration : IEntityTypeConfiguration<Place>
  {
    public void Configure(EntityTypeBuilder<Place> builder)
    {
      builder.ToTable("Places", table =>
      {
        table.HasCheckConstraint("CK_Places_Latitude", "[Latitude] BETWEEN -90 AND 90");
        table.HasCheckConstraint("CK_Places_Longitude", "[Longitude] BETWEEN -180 AND 180");
      });

      builder.HasKey(place => place.Id);
      builder.Property(place => place.Id).UseIdentityColumn();

      builder.Property(place => place.PublicId).IsRequired();
      builder.HasIndex(place => place.PublicId)
        .IsUnique()
        .HasDatabaseName("UX_Places_PublicId");

      builder.HasOne(place => place.Owner)
        .WithMany(user => user.OwnedPlaces)
        .HasForeignKey(place => place.OwnerUserId)
        .OnDelete(DeleteBehavior.NoAction);
      builder.HasIndex(place => place.OwnerUserId)
        .HasDatabaseName("IX_Places_OwnerUserId");

      builder.HasOne(place => place.Category)
        .WithMany(category => category.Places)
        .HasForeignKey(place => place.CategoryId)
        .OnDelete(DeleteBehavior.NoAction);
      builder.HasIndex(place => place.CategoryId)
        .HasFilter("[DeletedAt] IS NULL")
        .HasDatabaseName("IX_Places_Category_Active");

      builder.Property(place => place.Name)
        .HasMaxLength(100)
        .IsRequired();
      builder.Property(place => place.Latitude).HasColumnType("decimal(9,6)");
      builder.Property(place => place.Longitude).HasColumnType("decimal(9,6)");

      builder.Property(place => place.Geo)
        .HasColumnType("geography")
        .HasComputedColumnSql("geography::Point([Latitude], [Longitude], 4326)", stored: true);
      // EF Core does not model SQL Server spatial indexes; create SIX_Places_Geo in a migration.

      builder.Property(place => place.LogoKey)
        .HasMaxLength(255)
        .IsUnicode(false);
      builder.Property(place => place.Address).HasMaxLength(255);
      builder.Property(place => place.Phone)
        .HasMaxLength(20)
        .IsUnicode(false);
      builder.Property(place => place.Email).HasMaxLength(254);

      builder.Property(place => place.DeletedAt).HasColumnType("datetime2(3)");
      builder.Property(place => place.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(place => place.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");

      builder.Property(place => place.RowVersion).IsRowVersion();
    }
  }
}
