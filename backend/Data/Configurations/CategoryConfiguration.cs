using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class CategoryConfiguration : IEntityTypeConfiguration<Category>
  {
    public void Configure(EntityTypeBuilder<Category> builder)
    {
      builder.ToTable("Categories");

      builder.HasKey(category => category.Id);
      builder.Property(category => category.Id).UseIdentityColumn();

      builder.Property(category => category.Code)
        .HasMaxLength(50)
        .IsUnicode(false)
        .IsRequired();
      builder.HasIndex(category => category.Code)
        .IsUnique()
        .HasDatabaseName("UX_Categories_Code");

      builder.Property(category => category.Name)
        .HasMaxLength(100)
        .IsRequired();
      builder.Property(category => category.IconKey)
        .HasMaxLength(50)
        .IsUnicode(false);

      builder.Property(category => category.SortOrder).HasDefaultValue(0);
      builder.Property(category => category.IsActive)
        .HasDefaultValue(true)
        .HasSentinel(true);

      builder.Property(category => category.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(category => category.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");

      builder.Property(category => category.RowVersion).IsRowVersion();

      builder.HasIndex(category => new { category.IsActive, category.SortOrder })
        .HasDatabaseName("IX_Categories_Active_Sort");
    }
  }
}
