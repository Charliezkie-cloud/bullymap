# Middleware and Dependency Injection

## Middleware

- Keep middleware in dedicated files under `Middleware/`, one class per file, with a constructor that takes `RequestDelegate` and an `InvokeAsync(HttpContext context)` method.
- Register custom middleware through an extension method in `MiddlewareExtensions.cs` (for example `UseHealthMiddleware()`), then call that from `Program.cs`.
- Call `await _next(context)` when the request should continue. Do not call `next` when the middleware intentionally terminates the request.
- Use `UseWhen()` for conditional pipeline branches. Use `MapWhen()` only when branching the pipeline is appropriate.
- Do not put business logic in middleware; prefer endpoint filters, action filters, or services when middleware is unnecessary.

## Dependency Injection

- Register dependencies explicitly in `Program.cs` or a dedicated registration extension. Use constructor injection and avoid the service locator pattern or manually constructing application services.
- Match lifetimes to state: `Singleton` for application-wide shared instances with no scoped dependencies, `Scoped` for request-related services and (later) database contexts, and `Transient` for lightweight stateless services. Never inject a scoped service into a singleton.
- Avoid interfaces when there is only one implementation and no practical need for an abstraction.

## Related Documentation

- [Documentation index](README.md)
- [Request Pipeline](REQUEST_PIPELINE.md)
- [Code Style](CODE_STYLE.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
