using backend.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace backend.Data.Configurations
{
  public class ProfileConfiguration : IEntityTypeConfiguration<Profile>
  {
    public void Configure(EntityTypeBuilder<Profile> builder)
    {
      builder.ToTable("Profiles");

      builder.HasKey(profile => profile.UserId);
      builder.Property(profile => profile.UserId).ValueGeneratedNever();

      builder.HasOne(profile => profile.User)
        .WithOne(user => user.Profile)
        .HasForeignKey<Profile>(profile => profile.UserId)
        .OnDelete(DeleteBehavior.Cascade);

      builder.Property(profile => profile.FirstName)
        .HasMaxLength(100)
        .IsRequired();
      builder.Property(profile => profile.MiddleName).HasMaxLength(100);
      builder.Property(profile => profile.LastName)
        .HasMaxLength(100)
        .IsRequired();
      builder.Property(profile => profile.Suffix).HasMaxLength(20);
      builder.Property(profile => profile.BirthDate).HasColumnType("date");
      builder.Property(profile => profile.Phone)
        .HasMaxLength(20)
        .IsUnicode(false);
      builder.Property(profile => profile.Location).HasMaxLength(255);

      builder.Property(profile => profile.CreatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");
      builder.Property(profile => profile.UpdatedAt)
        .HasColumnType("datetime2(3)")
        .HasDefaultValueSql("SYSUTCDATETIME()");

      builder.Property(profile => profile.RowVersion).IsRowVersion();
    }
  }
}
