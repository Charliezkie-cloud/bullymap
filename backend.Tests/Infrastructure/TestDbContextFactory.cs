using backend.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace backend.Tests.Infrastructure
{
  public static class TestDbContextFactory
  {
    public static TestApplicationDbContext Create(params IInterceptor[] interceptors)
    {
      var options = new DbContextOptionsBuilder<ApplicationDbContext>()
        .UseInMemoryDatabase($"bullymap-tests-{Guid.NewGuid():N}");
      if (interceptors.Length > 0)
      {
        options.AddInterceptors(interceptors);
      }

      return new TestApplicationDbContext(options.Options);
    }
  }
}
