
using backend.Data;
using backend.Middleware;
using Microsoft.EntityFrameworkCore;

namespace backend
{
  public class Program
  {
    public static void Main(string[] args)
    {
      var builder = WebApplication.CreateBuilder(args);

      // Add services to the container.

      var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
      if (string.IsNullOrWhiteSpace(connectionString))
      {
        throw new InvalidOperationException("Connection string 'DefaultConnection' is not configured.");
      }

      builder.Services.AddDbContext<ApplicationDbContext>(options =>
        options.UseSqlServer(connectionString, sqlServerOptions => sqlServerOptions.UseNetTopologySuite()));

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
