# Request Pipeline

The request pipeline is composed in `Program.cs`. Registration order matters because requests pass through middleware in order and responses pass back in reverse.

## Request Pipeline Order (`Program.cs`)

1. `AddDbContext<ApplicationDbContext>()` with SQL Server and NetTopologySuite, reading `DefaultConnection` (startup fails if it is missing)
2. JWT options validation, `IPasswordHasher<User>`, `AuthService`, `CategoryService`, `PlaceService`, `PlaceSubmissionService`, `HistoryService`, and `UserFavoriteService`
3. `AddAuthentication().AddJwtBearer()`, category, place, place submission, history, and favorite authorization policies, and `AddRateLimiter()`
4. `AddControllers()` and `AddOpenApi()`
5. `MapOpenApi()` (Development only)
6. `UseWhen` matching paths starting with `/api/health`, which branches to `UseHealthMiddleware()`
7. `UseHttpsRedirection()`
8. `UseRateLimiter()`
9. `UseAuthentication()`
10. `UseAuthorization()`
11. `MapControllers()`

## Pipeline Rules

- Registration order matters; requests pass through middleware in order and responses pass back in reverse.
- `HealthMiddleware` writes `Health Controller Status: Ok!` with `Console.WriteLine` and then calls `_next(context)`. It does not terminate the request.
- Health and auth actions are anonymous. Category, place, place submission, history, and favorite actions apply their policies per method; add `[Authorize]` to future protected endpoints rather than changing the auth endpoints.
- Keep `Program.cs` limited to composition: service registration, middleware registration, and endpoint mapping.
- Put request-path branching in `Program.cs` via `UseWhen`; keep the middleware logic itself in `Middleware/`.

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Authorization](AUTHORIZATION.md)
- [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
