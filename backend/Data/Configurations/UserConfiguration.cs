using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace backend.Data.Configurations
{
  public class UserConfiguration : IEntityTypeConfiguration<User>
  {
    private static readonly ValueConverter<UserRole, string> RoleConverter = new(
      role => role.ToString().ToUpperInvariant(),
      value => Enum.Parse<UserRole>(value, ignoreCase: true));

    public void Configure(EntityTypeBuilder<User> builder)
    {
      builder.ToTable("Users", table =>
      {
        table.HasCheckConstraint("CK_Users_Role", "[Role] IN ('MEMBER', 'ADMIN')");
      });

      builder.HasKey(user => user.Id);
      builder.Property(user => user.Id).UseIdentityColumn();

      builder.Property(user => user.PublicId).IsRequired();
      builder.HasIndex(user => user.PublicId)
        .IsUnique()
        .HasDatabaseName("UX_Users_PublicId");

      builder.Property(user => user.Email)
        .HasMaxLength(254)
        .IsRequired();
      builder.HasIndex(user => user.Email)
        .IsUnique()
        .HasFilter("[DeletedAt] IS NULL")
        .HasDatabaseName("UX_Users_Email_Active");

      builder.Property(user => user.PasswordHash)
        .HasMaxLength(255)
        .IsUnicode(false)
        .IsRequired();

      builder.Property(user => user.Role)
        .HasConversion(RoleConverter)
        .HasColumnType("nvarchar(20)")
        .HasDefaultValueSql("'MEMBER'")
        .HasSentinel((UserRole)(-1))
        .IsRequired();

      builder.Property(user => user.DeletedAt).HasColumnType("datetime2(3)");
      builder.Property(user => user.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(user => user.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");

      builder.Property(user => user.RowVersion).IsRowVersion();
    }
  }
}
