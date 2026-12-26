using Microsoft.EntityFrameworkCore.Diagnostics;

namespace backend.Tests.Infrastructure
{
  public sealed class FailingSaveChangesInterceptor : SaveChangesInterceptor
  {
    public bool IsEnabled { get; set; } = true;

    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
      DbContextEventData eventData,
      InterceptionResult<int> result,
      CancellationToken cancellationToken = default)
    {
      if (IsEnabled)
      {
        throw new InvalidOperationException("Simulated database failure.");
      }

      return ValueTask.FromResult(result);
    }
  }
}
