# Project Structure

The backend is organized by feature and by the concerns each folder owns.

```
Program.cs                     Composition root: services, middleware pipeline, endpoint mapping
AGENTS.md                      Guidance entrypoint for AI coding agents
README.md                      High-level project overview and setup
Controllers/                   HTTP controllers
Authorization/                 Authorization policy names
DTOs/
  Auth/                        Registration/login request and response contracts
  Categories/                  Category request and response contracts
  Health/                      Health request/response contracts
  Places/                      Place request and response contracts
  PlaceSubmissions/            Place submission request and response contracts
  Histories/                   Viewed-place history request and response contracts
  Favorites/                   Favorite request and response contracts
  Profiles/                    Profile request and response contracts
Data/                          ApplicationDbContext and per-entity EF Core configurations
Docs/                          Official backend documentation
Middleware/                    Custom middleware and registration extensions
Migrations/                    EF Core migrations
Models/                        Domain/entity and enum models for the database design
Services/                      Application services and supporting types, grouped by feature
  Auth/                        Authentication, account validation, and JWT settings
  Categories/                  Category service, results, and failure types
  Histories/                   History service, results, and failure types
  ImageStorage/                Image processing, validation, S3 storage, and storage settings
  Places/                      Place service, results, and failure types
  PlaceSubmissions/            Place submission service, results, and failure types
  Profiles/                    Profile service, results, and failure types
  Favorites/                   Favorite service, results, and failure types
Properties/launchSettings.json Launch profiles (http, https)
appsettings.json               Base configuration
appsettings.Development.json   Development overrides
backend.csproj                 Project configuration and package references
backend.slnx                   Solution
HTTP/                          Per-controller .http request files for local testing
../backend.Tests/              xUnit tests, fake image storage, and in-memory test host
```

## Structure Rules

- Preserve this structure unless a change is necessary.
- `Services/` contains application services kept out of controllers, grouped by feature. Each folder holds the service with its result/failure enums, options, and interfaces, and its namespace mirrors the folder (for example `backend.Services.Auth`).
- Name service and DTO feature folders after the owning controller's feature (for example `FavoritesController` → `Services/Favorites/` and `DTOs/Favorites/`). Name files and types with the singular feature noun (for example `FavoriteService`, `CreateFavoriteRequestDto`). Shared image validation, processing, and S3 access live under `Services/ImageStorage/`. Add a service only when there is real behavior to own.
- Keep S3 access behind `IImageStorage`; controllers and application services must not depend on `IAmazonS3`. See [Image Storage](IMAGE_STORAGE.md).
- Tests live in the separate `backend.Tests` project and use fakes and in-memory data rather than production services. See [Testing](TESTING.md).
- Do not delete the `Models/DO NOT DELETE` placeholder file.
- Put backend documentation in `Docs/` and register it in the [documentation index](README.md).

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Commands](COMMANDS.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
