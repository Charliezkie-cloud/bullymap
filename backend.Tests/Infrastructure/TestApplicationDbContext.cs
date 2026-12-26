using backend.Data;
using backend.Models;
using Microsoft.EntityFrameworkCore;

namespace backend.Tests.Infrastructure
{
  public sealed class TestApplicationDbContext : ApplicationDbContext
  {
    public TestApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
      : base(options)
    {
    }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
      base.OnModelCreating(modelBuilder);
      modelBuilder.Entity<Place>().Ignore(place => place.Geo);
    }
  }
}
