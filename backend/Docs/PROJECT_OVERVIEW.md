# Project Overview

This page describes what the Bully Map backend is, its current capabilities, and the core technologies it uses.

## Technology and Current State

- ASP.NET Core Web API on .NET 11 (`net11.0`) using MVC controllers.
- Current state: health, authentication, profile and credential CRUD (Member self-service and Admin full access), category, place, place submission, history, and favorite CRUD endpoints; Admin submission approval and rejection; member clear-history and clear-favorites; multipart logo upload, replacement, and removal backed by S3 and CloudFront; JWT bearer authentication with role policies; one route-scoped middleware; OpenAPI; EF Core migrations; and an xUnit test project. The schema models accounts, profiles, categories, places, submissions, favorites, and histories; favorites and histories accept live catalog places and private Mapbox location snapshots. Email verification, password recovery, refresh tokens, category seed data, and client sync do not exist yet.
- `Nullable` and `ImplicitUsings` are enabled in `backend.csproj`.
- NuGet dependencies: `Microsoft.AspNetCore.Authentication.JwtBearer`, `Microsoft.AspNetCore.OpenApi`, `Microsoft.EntityFrameworkCore.SqlServer`, and `Microsoft.EntityFrameworkCore.SqlServer.NetTopologySuite` 11.0.1; `Microsoft.EntityFrameworkCore.Design` 11.0.1 for design-time tooling; `AWSSDK.S3` 4.1.100.2 and `AWSSDK.Extensions.NETCore.Setup` 4.1.100.1 for object storage; and `SkiaSharp` with `SkiaSharp.NativeAssets.Linux.NoDependencies` 4.159.0 for image decoding and re-encoding. `Microsoft.Bcl.Cryptography` 10.0.16 is referenced directly to keep the patched transitive version used by the SQL client and JWT stack. Prefer built-in framework features before adding packages.
- Official documentation: [ASP.NET Core documentation](https://learn.microsoft.com/en-us/aspnet/core/?view=aspnetcore-11.0).

The database design covers more than the current API implements. See [Database Design](DATABASE_DESIGN.md) for the target schema and known gaps, and [Image Storage](IMAGE_STORAGE.md) for logo limits and AWS setup.

## Related Documentation

- [Documentation index](README.md)
- [Database Design](DATABASE_DESIGN.md)
- [Image Storage](IMAGE_STORAGE.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Commands](COMMANDS.md)
