# Validation, Errors, Security, and Configuration

## Validation and Errors

- Validate incoming request data at API boundaries and keep business validation separate from HTTP-specific validation.
- Use `ProblemDetails` for consistent error responses once centralized exception handling is added. There is no exception-handling middleware or `IExceptionHandler` configured yet.
- Never expose stack traces, database errors, secrets, or internal implementation details to clients.
- Do not catch exceptions unless they can be handled, translated, enriched, or logged meaningfully. Log unexpected exceptions with useful context, and avoid logging the same exception in multiple layers.
- Never log authentication tokens, passwords, personal information, or other sensitive data.

## Security and Configuration

- Never hardcode API keys, passwords, connection strings, or other secrets. Put non-sensitive defaults in `appsettings.json` and secrets in environment variables or user secrets.
- Keep development and production configuration separate, and do not hardcode environment-specific URLs or settings.
- Use `ILogger<T>` for new logging. `HealthMiddleware` currently uses `Console.WriteLine`; treat that as existing code, not a pattern to copy.
- Validate and sanitize untrusted input. Keep using parameterized queries through EF Core. Configure CORS with explicit trusted origins before adding browser clients, and protect new resource endpoints with authentication and role authorization instead of leaving them open.
- Use rate limiting for endpoints susceptible to abuse when they are introduced.

## Related Documentation

- [Documentation index](README.md)
- [Authentication](AUTHENTICATION.md)
- [Authorization](AUTHORIZATION.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
- [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md)
- [Testing](TESTING.md)
