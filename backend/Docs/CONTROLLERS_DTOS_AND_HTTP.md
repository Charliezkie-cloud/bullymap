# Controllers, DTOs, and HTTP

## Controllers and Routing

- Use `[ApiController]` on API controllers and inherit from `ControllerBase`. Existing controllers use `[Route("api/[controller]")]`.
- Use plural resource names for new collection endpoints (for example `/api/users`). The existing `/api/health` route matches `HealthController`; do not rename it.
- Use `[HttpGet]`, `[HttpPost]`, `[HttpPut]`, `[HttpPatch]`, and `[HttpDelete]` according to HTTP semantics.
- Use route parameters for resource identifiers and query parameters for filtering, sorting, searching, and pagination.
- Use `[FromRoute]`, `[FromQuery]`, and `[FromBody]` when explicit binding improves clarity.
- Use `ActionResult<T>` when the response type is known and outcomes vary; use `IActionResult` for flexible responses.

## Status Codes

Return appropriate status codes:

- `200 OK`: successful retrieval or update with a response body.
- `201 Created`: successful resource creation.
- `204 No Content`: successful operation without a response body.
- `400 Bad Request`: invalid request.
- `401 Unauthorized`: unauthenticated request.
- `403 Forbidden`: authenticated request without sufficient permission.
- `404 Not Found`: missing resource.
- `409 Conflict`: conflicting resource state.
- `500 Internal Server Error`: unexpected server failure.

## Responses, DTOs, and Async Work

- Use `CreatedAtAction()` or `CreatedAtRoute()` when creating resources. Do not return `200 OK` for every successful operation.
- Accept a `CancellationToken` for asynchronous work and pass it through asynchronous methods.
- Do not expose database entities as API responses. Define request and response DTOs for new contracts.
- Keep controller actions small and focused; do not put business logic or data access in them.

## Related Documentation

- [Documentation index](README.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Code Style](CODE_STYLE.md)
- [Control Flow](CONTROL_FLOW.md)
- [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md)
- [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md)
