
using backend.Middleware;

namespace backend
{
  public class Program
  {
    public static void Main(string[] args)
    {
      var builder = WebApplication.CreateBuilder(args);

      // Add services to the container.

      builder.Services.AddControllers();
      // Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi
      builder.Services.AddOpenApi();

      var app = builder.Build();

      // Configure the HTTP request pipeline.
      if (app.Environment.IsDevelopment())
      {
        app.MapOpenApi();
      }

      string[] includedRoutes = new[]
      {
        "/api/health"
      };

      app.UseWhen(
        context => includedRoutes.Any(route => context.Request.Path.StartsWithSegments(route)),
        branch =>
        {
          branch.UseHealthMiddleware();
        }
      );

      app.UseHttpsRedirection();

      app.UseAuthorization();

      app.MapControllers();

      app.Run();
    }
  }
}
