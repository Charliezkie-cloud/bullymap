namespace backend.Middleware
{
  public static class MiddlewareExtensions
  {
    public static IApplicationBuilder UseHealthMiddleware(this IApplicationBuilder builder)
    {
      return builder.UseMiddleware<HealthMiddleware>();
    }
  }
}
