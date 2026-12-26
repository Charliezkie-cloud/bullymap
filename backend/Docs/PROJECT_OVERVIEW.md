# Project Overview

This page describes what the Bully Map backend is, its current capabilities, and the core technologies it uses.

## Technology and Current State

- ASP.NET Core Web API on .NET 11 (`net11.0`) using MVC controllers.
- Current state: health, authentication, category, place, place submission, history, and favorite CRUD endpoints; Admin submission approval and rejection; member clear-history and clear-favorites; JWT bearer authentication with role policies; one route-scoped middleware; OpenAPI; and EF Core migrations. The schema models accounts, profiles, categories, places, submissions, favorites, and histories. Email verification, password recovery, refresh tokens, category seed data, client sync, and an automated test project do not exist yet.
- `Nullable` and `ImplicitUsings` are enabled in `backend.csproj`.
- NuGet dependencies: `Microsoft.AspNetCore.Authentication.JwtBearer`, `Microsoft.AspNetCore.OpenApi`, `Microsoft.EntityFrameworkCore.SqlServer`, and `Microsoft.EntityFrameworkCore.SqlServer.NetTopologySuite` 11.0.1, plus `Microsoft.EntityFrameworkCore.Design` 11.0.1 for design-time tooling. `Microsoft.Bcl.Cryptography` 10.0.16 is referenced directly to keep the patched transitive version used by the SQL client and JWT stack. Prefer built-in framework features before adding packages.
- Official documentation: [ASP.NET Core documentation](https://learn.microsoft.com/en-us/aspnet/core/?view=aspnetcore-11.0).

The database design covers more than the current API implements. See [Database Design](DATABASE_DESIGN.md) for the target schema and known gaps.

## Related Documentation

- [Documentation index](README.md)
- [Database Design](DATABASE_DESIGN.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Commands](COMMANDS.md)
