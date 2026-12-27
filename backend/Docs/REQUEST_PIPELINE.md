# Request Pipeline

The request pipeline is composed in `Program.cs`. Registration order matters because requests pass through middleware in order and responses pass back in reverse.

## Request Pipeline Order (`Program.cs`)

1. `AddDbContext<ApplicationDbContext>()` with SQL Server and NetTopologySuite, reading `DefaultConnection` (startup fails if it is missing)
2. AWS SDK options and the S3 client, storage options validation, `LogoImageProcessor`, and `IImageStorage`/`S3ImageStorage`
3. JWT options validation, `IPasswordHasher<User>`, `AuthService`, `CategoryService`, `PlaceService`, `PlaceSubmissionService`, `HistoryService`, `UserFavoriteService`, and `ProfileService`
4. `AddAuthentication().AddJwtBearer()`, category, place, place submission, history, favorite, and profile authorization policies, and `AddRateLimiter()`
5. `AddControllers()` and `AddOpenApi()`
6. `MapOpenApi()` (Development only)
7. `UseWhen` matching paths starting with `/api/health`, which branches to `UseHealthMiddleware()`
8. `UseHttpsRedirection()`
9. `UseRateLimiter()`
10. `UseAuthentication()`
11. `UseAuthorization()`
12. `MapControllers()`

## Pipeline Rules

- Registration order matters; requests pass through middleware in order and responses pass back in reverse.
- `HealthMiddleware` writes `Health Controller Status: Ok!` with `Console.WriteLine` and then calls `_next(context)`. It does not terminate the request.
- Health and auth actions are anonymous. Category, place, place submission, history, favorite, and profile actions apply their policies per method; add `[Authorize]` to future protected endpoints rather than changing the auth endpoints.
- Keep `Program.cs` limited to composition: service registration, middleware registration, and endpoint mapping.
- Startup validates JWT and storage configuration. `Storage:Bucket` and an absolute HTTPS `Storage:PublicBaseUrl` are required; AWS credentials use the SDK default chain. See [Image Storage](IMAGE_STORAGE.md).
- Put request-path branching in `Program.cs` via `UseWhen`; keep the middleware logic itself in `Middleware/`.

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Authorization](AUTHORIZATION.md)
- [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
