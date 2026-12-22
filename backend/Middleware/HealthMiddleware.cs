namespace backend.Middleware
{
  public class HealthMiddleware
  {
    private readonly RequestDelegate _next;

    public HealthMiddleware(RequestDelegate next)
    {
      _next = next;
    }

    public async Task InvokeAsync(HttpContext context)
    {
      Console.WriteLine("Health Controller Status: Ok!");

      await _next(context);
    }
  }
}
