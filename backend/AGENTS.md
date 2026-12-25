# AGENTS.md

Guidance for AI coding agents and contributors working on the Bully Map backend API.

## Project Overview

- ASP.NET Core Web API on .NET 11 (`net11.0`) using MVC controllers.
- Current state: health, authentication, category, place, and place submission CRUD endpoints plus Admin submission approval and rejection; JWT bearer authentication with role policies; one route-scoped middleware; OpenAPI; and EF Core migrations. The schema models accounts, profiles, categories, places, submissions, favorites, and views. Email verification, password recovery, refresh tokens, category seed data, and an automated test project do not exist yet.
- `Nullable` and `ImplicitUsings` are enabled in `backend.csproj`.
- NuGet dependencies: `Microsoft.AspNetCore.Authentication.JwtBearer`, `Microsoft.AspNetCore.OpenApi`, `Microsoft.EntityFrameworkCore.SqlServer`, and `Microsoft.EntityFrameworkCore.SqlServer.NetTopologySuite` 11.0.1, plus `Microsoft.EntityFrameworkCore.Design` 11.0.1 for design-time tooling. `Microsoft.Bcl.Cryptography` 10.0.16 is referenced directly to keep the patched transitive version used by the SQL client and JWT stack. Prefer built-in framework features before adding packages.
- Official documentation: https://learn.microsoft.com/en-us/aspnet/core/?view=aspnetcore-11.0

## Database Design

- [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md) is the target-state database design. It defines the schema, relationships, invariants, admin review workflow, Flutter client mapping, and known gaps.
- The schema is modeled by `Models/` and `Data/`, has EF Core migrations in `Migrations/`, and EF Core is registered against `DefaultConnection` from `appsettings.Development.json`. Registration, login, category CRUD, place CRUD, place submission CRUD, and Admin submission approval and rejection use the account, profile, category, place, and submission tables; the remaining APIs, category seed data, and sync code do not exist. Do not mistake the design for current behavior.
- EF Core cannot represent SQL Server spatial indexes in the model. The `Places.Geo` computed column is mapped, but `SIX_Places_Geo` must be created with explicit SQL in the migration that creates the schema.
- Read the design before adding persistence, entity models, migrations, authentication, or database-backed API contracts.
- Follow its key decisions: UUIDv7 public IDs, account-scoped ownership, admin-only catalog and category management, moderated business submissions, view-based history, and soft deletes with explicit tombstones.
- Do not copy the Flutter client's Drift tables directly. The client uses implicit local ownership and display snapshots; the backend design is user-scoped and normalized.
- Keep [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md) updated when the schema, data rules, or moderation workflow changes.

## Commands

Run from this directory:

- Build: `dotnet build` (equivalent: `dotnet build backend.slnx`)
- Run with the HTTP profile: `dotnet run --launch-profile http` (http://localhost:5194)
- Run with the HTTPS profile: `dotnet run --launch-profile https` (https://localhost:7052, http://localhost:5194)
- Set the JWT signing key before running: `$env:Jwt__SigningKey='<at least 32 bytes>'`. It is required but never committed.
- Format: `dotnet format`; verify only: `dotnet format --verify-no-changes`
- Inspect the EF model in Development: `$env:ASPNETCORE_ENVIRONMENT='Development'; dotnet ef dbcontext info`

- There is no `.editorconfig`. Existing files use 2-space indentation, and formatter defaults may not match that style. Match the surrounding style by hand and do not run a repo-wide format as part of an unrelated change.
- There is no test project, so `dotnet test` is not a current check. Add a test project before relying on it.

Build after every code change, and exercise changed endpoints with `backend.http` or an HTTP client.

## Project Structure

```
Program.cs                     Composition root: services, middleware pipeline, endpoint mapping
Controllers/                   HTTP controllers
Authorization/                 Authorization policy names
DTOs/
  Auth/                        Registration/login request and response contracts
  Categories/                  Category request and response contracts
  Health/                      Health request/response contracts
  Places/                      Place request and response contracts
  PlaceSubmissions/             Place submission request and response contracts
Data/                          ApplicationDbContext and per-entity EF Core configurations
Middleware/                    Custom middleware and registration extensions
Models/                        Domain/entity and enum models for the database design
Services/                      Application services, including authentication, categories, places, submissions, and JWT settings
Properties/launchSettings.json Launch profiles (http, https)
appsettings.json               Base configuration
appsettings.Development.json   Development overrides
backend.csproj                 Project configuration and package references
backend.slnx                   Solution
backend.http                   Ready-made requests for local testing
```

- Preserve this structure unless a change is necessary.
- `Services/` contains application services kept out of controllers, including authentication, categories, places, and place submissions. Add a service only when there is real behavior to own.
- Do not delete the `Models/DO NOT DELETE` placeholder file.

## Current API and Pipeline

### Endpoints

- `GET /api/health` → `200 OK` with body `{"status":"Ok"}`, produced from `HealthResponseDto`.
- `POST /api/auth/register` → `201 Created` with a JWT and the new user/profile; validation failures return `400`, an active duplicate email returns `409`.
- `POST /api/auth/login` → `200 OK` with the same JWT response shape; missing fields return `400`, bad or deleted credentials return one generic `401`.
- `GET /api/categories` → `200 OK` with active categories ordered by `SortOrder`, then `Name`, then `Code`. `includeInactive=true` includes inactive categories. Both Members and Admins can read.
- `GET /api/categories/{code}` → `200 OK` for a category in any active state, or `404`. Both Members and Admins can read.
- `POST /api/categories` → `201 Created` for an Admin, with validation failures returning `400` and duplicate codes returning `409`.
- `PUT /api/categories/{code}` → `200 OK` for an Admin; `400` for validation, `404` when absent, and `409` for save conflicts. `Code` is immutable; update requests contain only mutable fields.
- `DELETE /api/categories/{code}` → `204 No Content` for an unreferenced category, `404` when absent, and `409` when a place or submission references it. Deactivate referenced categories instead.
- `GET /api/places` → `200 OK` with live places ordered by `Name`, then `PublicId`. Both Members and Admins can read.
- `GET /api/places/{publicId}` → `200 OK` for a live place, or `404` when absent or soft-deleted. Both Members and Admins can read.
- `POST /api/places` → `201 Created` for an Admin, with validation failures returning `400` and a concurrently removed referenced record returning `409`. `OwnerUserId` is optional.
- `PUT /api/places/{publicId}` → `200 OK` for an Admin with the full set of mutable fields; `400` for validation, `404` when absent or soft-deleted, and `409` for concurrency or referenced-record removal conflicts. Logo key is preserved. Supplying `OwnerUserId` changes ownership; omitting it or sending null preserves the current owner.
- `DELETE /api/places/{publicId}` → `204 No Content` for an Admin; soft-deletes the place so favorites, views, and submissions retain their references. Returns `404` when absent or already deleted, and `409` for concurrent changes.
- `GET /api/place-submissions` → `200 OK` with submissions ordered by `CreatedAt` descending, then `PublicId` descending. Members receive only their own submissions; Admins receive all submissions.
- `GET /api/place-submissions/{publicId}` → `200 OK` for an Admin or the submitter. A Member requesting another user's submission receives `404` so its existence is not revealed.
- `POST /api/place-submissions` → `201 Created` for a Member or Admin. The authenticated caller is the submitter, `Status` starts as `PENDING`, and the server generates a UUIDv7. A new listing has no `PlacePublicId`; an edit must target a live place. Members may target only places they own, while Admins may target any live place. Validation failures return `400`, a non-owned Member target returns `403`, a referenced record removed concurrently returns `409`, and a place that already has a pending submission returns `409`.
- `PUT /api/place-submissions/{publicId}` → `200 OK` for an Admin or the submitter with the full set of mutable submission content. Members may update only their own pending submissions; a Member requesting another user's submission receives `404`, and a Member updating a non-pending submission receives `409`. Admins may update any submission in any status. Target place, submitter, status, review data, and logo key are preserved. Returns `400` for validation, `404` when absent, and `409` for concurrency or a concurrently removed category. An inactive category is accepted only when it is the submission's current category.
- `POST /api/place-submissions/{publicId}/approve` → `200 OK` for an Admin with the reviewed submission. Pending and rejected submissions can be approved. Approving a new listing creates a live `Place` with the submitter as owner and fills the submission's `PlaceId`; re-approving a previously approved new listing clears `Places.DeletedAt` on its existing place and re-applies the submission values; approving an edit updates the target live `Place`. Re-approval of a rejected edit requires its target place to still be live. Both actions happen in one transaction; approval requires the submission category to be active, except that an edit may retain the target place's current inactive category. `IsNewListing` is set when the submission is created and preserved through review. Returns `404` when absent and `409` when the status is neither pending nor rejected, the target place was removed, the category is inactive, or a concurrency or referenced-record conflict occurs.
- `POST /api/place-submissions/{publicId}/reject` → `200 OK` for an Admin with a required `rejectionReason` (at most 1000 characters). Pending and approved submissions can be rejected. Rejecting an approved submission sets `Places.DeletedAt` on its place, but only when `IsNewListing` is true; rejecting an approved edit returns `409`. Rejection records the reviewer, time, and reason and otherwise leaves places unchanged. Returns `400` for a missing or invalid reason, `404` when absent, and `409` when the status is neither pending nor approved, for an approved edit, or for concurrency or referenced-record conflicts.
- `DELETE /api/place-submissions/{publicId}` → `204 No Content` for an Admin or the submitter. A Member requesting deletion of another user's submission receives `404`. Deletion is physical, permitted in any status, and leaves the target place unchanged. Returns `404` when absent and `409` for concurrent changes.
- OpenAPI document: `/openapi/v1.json`. `AddOpenApi()` is registered always; `MapOpenApi()` and the document endpoint exist only in Development. There is no Swagger UI.
- The health endpoint is a normal controller action. It is not ASP.NET Core Health Checks; `AddHealthChecks()` and `MapHealthChecks()` are not used.
- `backend.http` contains auth, category, place, and place submission examples plus a leftover `/weatherforecast/` request from the template. That endpoint does not exist.

### Authorization

- `CategoriesRead` permits `Member` and `Admin` and protects both category GET actions. `CategoriesManage` permits only `Admin` and protects POST, PUT, and DELETE.
- `PlacesRead` permits `Member` and `Admin` and protects both place GET actions. `PlacesManage` permits only `Admin` and protects POST, PUT, and DELETE.
- `PlaceSubmissionsRead`, `PlaceSubmissionsCreate`, `PlaceSubmissionsUpdate`, and `PlaceSubmissionsDelete` permit `Member` and `Admin`. `PlaceSubmissionsReview` permits only `Admin` and protects approve and reject. Member ownership, pending-status, and review-transition restrictions are enforced in `PlaceSubmissionService`, not by the role policies alone.
- The policies are registered in `Program.cs` and applied per action with `[Authorize(Policy = ...)]`; `CategoryPolicies`, `PlacePolicies`, and `PlaceSubmissionPolicies` hold the names. A missing token returns `401`, a Member attempting a review action returns `403`, and a Member reading, updating, or deleting another user's submission receives `404`.
- `PlaceSubmissionService` owns submission validation, public-ID resolution, role-scoped reads, submitter and target-place checks, pending-submission enforcement, CRUD persistence, review transitions, and conflict translation. Approvals and rejections resolve the reviewer, enforce the allowed status transitions, and rely on the submission and place `RowVersion` values to reject concurrent reviews. The persisted `IsNewListing` flag distinguishes submissions that created their place from edits, so only the former can be rejected after approval. Admin reads include every user's submissions; Member reads are filtered by the JWT `sub` public ID. Responses expose the submission and target-place public UUIDs, the submitter and reviewer as public UUIDs, and status as `PENDING`, `APPROVED`, or `REJECTED`, never internal numeric IDs.
- Submission request and response contracts exclude logo keys and review mutations; review state changes only through the Admin review actions. Updates replace proposed business content only. Members may update their own pending submissions in place; corrections to approved or rejected submissions require creating a new submission.
- `CategoryService` owns category validation, ordering, CRUD persistence, and conflict translation. Responses use DTOs and expose `Code` as the identifier, never the internal numeric `Id`.
- Category codes are immutable uppercase ASCII tokens. Names are display text. Deactivation is used instead of deleting referenced categories, and category deletion checks both places and submissions.
- `PlaceService` owns place validation, category and owner resolution, live-row filtering, CRUD persistence, and conflict translation. Responses expose the UUIDv7 `PublicId`, category code, contact fields, and owner as the user's public UUID, never internal numeric IDs. Creates without `OwnerUserId` are admin-managed catalog places. On update, a supplied owner must be an active user; omitting it or sending null preserves the current owner. Updates never clear ownership, and deletes preserve it.
- Place request and response contracts exclude logo keys. Logos need an upload pipeline and URL resolution that do not exist yet; an existing place's logo key is preserved across updates. Deletes are soft deletes, leave referenced favorites, views, and submissions intact, and exclude the row from subsequent reads.

### Authentication

- `AuthService` owns validation, password hashing, user/profile creation, login verification, and token issuance. The controller only maps results to HTTP.
- Registration creates one `User` and one `Profile` in a single `SaveChangesAsync` call. It always assigns `Member`; roles never come from the request.
- Passwords are hashed with the framework `PasswordHasher<User>`. Login accepts the same password without trimming and rehashes when requested.
- Tokens are HS256 JWTs with the public UUIDv7 as `sub`, plus `email`, `role`, and `jti`. They expire after the configured lifetime; there are no refresh tokens, revocation, email verification, or password recovery.
- Access tokens are returned only in the response body. Signing keys and passwords must never be logged, committed, or returned.
- The signing key is read from `Jwt:SigningKey` through environment configuration/user secrets and must be at least 32 bytes. Issuer, audience, and access-token minutes are non-secret settings in `appsettings.json`. Startup fails when required JWT settings are invalid.
- Auth endpoints have a fixed-window limit of 10 requests per minute per connection IP.
- Registration trims strings and rejects invalid characters instead of stripping them. Unicode letters and combining marks, spaces, apostrophes, hyphens, and periods are allowed in names; digits, emoji, and other symbols are rejected. Suffix must be blank or one of `Jr.`, `Sr.`, `II`, `III`, `IV`, or `V`. Email is a practical ASCII address with no consecutive/leading/trailing local-part dots. Phone must be E.164. Location allows letters, digits, spaces, comma, period, apostrophe, hyphen, slash, and `#`. Passwords are never character-filtered.
- There is no server profile-update endpoint; the Flutter profile screen remains local.

### Request pipeline order (`Program.cs`)

1. `AddDbContext<ApplicationDbContext>()` with SQL Server and NetTopologySuite, reading `DefaultConnection` (startup fails if it is missing)
2. JWT options validation, `IPasswordHasher<User>`, `AuthService`, `CategoryService`, `PlaceService`, and `PlaceSubmissionService`
3. `AddAuthentication().AddJwtBearer()`, category, place, and place submission authorization policies, and `AddRateLimiter()`
4. `AddControllers()` and `AddOpenApi()`
5. `MapOpenApi()` (Development only)
6. `UseWhen` matching paths starting with `/api/health`, which branches to `UseHealthMiddleware()`
7. `UseHttpsRedirection()`
8. `UseRateLimiter()`
9. `UseAuthentication()`
10. `UseAuthorization()`
11. `MapControllers()`

- Registration order matters; requests pass through middleware in order and responses pass back in reverse.
- `HealthMiddleware` writes `Health Controller Status: Ok!` with `Console.WriteLine` and then calls `_next(context)`. It does not terminate the request.
- Health and auth actions are anonymous. Category, place, and place submission actions apply their policies per method; add `[Authorize]` to future protected endpoints rather than changing the auth endpoints.
- Keep `Program.cs` limited to composition: service registration, middleware registration, and endpoint mapping.
- Put request-path branching in `Program.cs` via `UseWhen`; keep the middleware logic itself in `Middleware/`.

## Code Style

- Root namespace is lowercase `backend`. Use `backend.<Folder>` for folder namespaces (for example `backend.DTOs.Health`).
- Use block-scoped `namespace` declarations, not file-scoped ones.
- Use 2-space indentation and Allman braces. Match the surrounding file.
- One public type per file; name the file after the public type.
- `Program.cs` declares `backend.Program` with an explicit `Main`.

Observed DTO pattern:

```csharp
namespace backend.DTOs.Health
{
  public class HealthResponseDto
  {
    public string? Status { get; set; }
  }
}
```

Naming and language rules:

- `PascalCase`: types, methods, properties, constants, static readonly fields.
- Prefix interfaces with `I` only when an interface is actually needed.
- `camelCase`: locals and parameters. `_camelCase`: private instance fields.
- Async methods end in `Async`. Booleans read as state (`isActive`, `hasPermission`).
- Enable nullable annotations and fix warnings; use `T?` for nullable values instead of suppressing warnings.
- Use `var` when the type is obvious from the right side; otherwise write the explicit type.
- Use `string.Empty` instead of `""`, interpolation over concatenation, and `nameof()` for member names.
- Use `is null` / `is not null`; use pattern matching when it improves readability.
- Use properties, not public fields. Avoid `dynamic` and unnecessary `#region`s.
- Do not add `ConfigureAwait(false)` in ASP.NET Core application code.
- Keep DTOs under `DTOs/<Feature>/` with a `Dto` suffix and follow the existing class-with-nullable-properties style. Do not change existing response shapes without a concrete need.
- Record types and interfaces are fine when they have a concrete benefit; avoid introducing abstractions for their own sake.

## Control Flow

- Prefer guard clauses and early returns over nested `if`/`else`. Do not write `else` after `return`, `throw`, `break`, or `continue`.
- Use `switch` expressions for simple value-based decisions and `switch` statements for multi-branch operations.
- Avoid nested ternaries.
- Use `foreach` for straightforward iteration; use LINQ only when it is clearer and side-effect free. Do not use LINQ for operations with side effects.
- Do not use exceptions for expected outcomes. Never swallow exceptions or leave `catch` blocks empty.

Bad:

```csharp
if (id > 0)
{
  var item = await _service.GetAsync(id, cancellationToken);
  if (item is not null)
  {
    return Ok(item);
  }
  else
  {
    return NotFound();
  }
}
else
{
  return BadRequest();
}
```

Good:

```csharp
if (id <= 0)
{
  return BadRequest();
}

var item = await _service.GetAsync(id, cancellationToken);
if (item is null)
{
  return NotFound();
}

return Ok(item);
```

## Controllers, DTOs, and HTTP

- Use `[ApiController]` on API controllers and inherit from `ControllerBase`. Existing controllers use `[Route("api/[controller]")]`.
- Use plural resource names for new collection endpoints (for example `/api/users`). The existing `/api/health` route matches `HealthController`; do not rename it.
- Use `[HttpGet]`, `[HttpPost]`, `[HttpPut]`, `[HttpPatch]`, and `[HttpDelete]` according to HTTP semantics.
- Use route parameters for resource identifiers and query parameters for filtering, sorting, searching, and pagination.
- Use `[FromRoute]`, `[FromQuery]`, and `[FromBody]` when explicit binding improves clarity.
- Use `ActionResult<T>` when the response type is known and outcomes vary; use `IActionResult` for flexible responses.
- Return appropriate status codes:
  - `200 OK`: successful retrieval or update with a response body.
  - `201 Created`: successful resource creation.
  - `204 No Content`: successful operation without a response body.
  - `400 Bad Request`: invalid request.
  - `401 Unauthorized`: unauthenticated request.
  - `403 Forbidden`: authenticated request without sufficient permission.
  - `404 Not Found`: missing resource.
  - `409 Conflict`: conflicting resource state.
  - `500 Internal Server Error`: unexpected server failure.
- Use `CreatedAtAction()` or `CreatedAtRoute()` when creating resources. Do not return `200 OK` for every successful operation.
- Accept a `CancellationToken` for asynchronous work and pass it through asynchronous methods.
- Do not expose database entities as API responses. Define request and response DTOs for new contracts.
- Keep controller actions small and focused; do not put business logic or data access in them.

## Middleware and Dependency Injection

- Keep middleware in dedicated files under `Middleware/`, one class per file, with a constructor that takes `RequestDelegate` and an `InvokeAsync(HttpContext context)` method.
- Register custom middleware through an extension method in `MiddlewareExtensions.cs` (for example `UseHealthMiddleware()`), then call that from `Program.cs`.
- Call `await _next(context)` when the request should continue. Do not call `next` when the middleware intentionally terminates the request.
- Use `UseWhen()` for conditional pipeline branches. Use `MapWhen()` only when branching the pipeline is appropriate.
- Do not put business logic in middleware; prefer endpoint filters, action filters, or services when middleware is unnecessary.
- Register dependencies explicitly in `Program.cs` or a dedicated registration extension. Use constructor injection and avoid the service locator pattern or manually constructing application services.
- Match lifetimes to state: `Singleton` for application-wide shared instances with no scoped dependencies, `Scoped` for request-related services and (later) database contexts, and `Transient` for lightweight stateless services. Never inject a scoped service into a singleton.
- Avoid interfaces when there is only one implementation and no practical need for an abstraction.

## Validation, Errors, Security, and Configuration

- Validate incoming request data at API boundaries and keep business validation separate from HTTP-specific validation.
- Use `ProblemDetails` for consistent error responses once centralized exception handling is added. There is no exception-handling middleware or `IExceptionHandler` configured yet.
- Never expose stack traces, database errors, secrets, or internal implementation details to clients.
- Do not catch exceptions unless they can be handled, translated, enriched, or logged meaningfully. Log unexpected exceptions with useful context, and avoid logging the same exception in multiple layers.
- Never log authentication tokens, passwords, personal information, or other sensitive data.
- Never hardcode API keys, passwords, connection strings, or other secrets. Put non-sensitive defaults in `appsettings.json` and secrets in environment variables or user secrets.
- Keep development and production configuration separate, and do not hardcode environment-specific URLs or settings.
- Use `ILogger<T>` for new logging. `HealthMiddleware` currently uses `Console.WriteLine`; treat that as existing code, not a pattern to copy.
- Validate and sanitize untrusted input. Keep using parameterized queries through EF Core. Configure CORS with explicit trusted origins before adding browser clients, and protect new resource endpoints with authentication and role authorization instead of leaving them open.
- Use rate limiting for endpoints susceptible to abuse when they are introduced.

## Testing

- There is no test project yet. When tests are introduced, create a test project in the solution and run `dotnet test`.
- Test endpoint contracts, validation, and expected failure paths, not only successful responses.
- Keep tests independent and deterministic; do not depend on production databases or external services.
- Use descriptive test names that state the expected behavior, and fix compiler warnings instead of ignoring them.

## Git and Maintenance

- Write descriptive commit messages, keep each commit focused on one logical change, and review the diff before committing.
- Never commit secrets, local user files (for example `backend.csproj.user`), or build output; `bin/` and `obj/` are ignored by `.gitignore`.
- Update `.gitignore` when adding new tooling or generated files.
- Do not rewrite shared Git history without explicit permission.
- Remove unused imports, dead code, and obsolete dependencies. Keep NuGet dependencies minimal and update them deliberately.
- Do not leave temporary debugging statements in production code. Avoid unrelated refactoring while implementing a requested feature.
- Keep this file updated when the API surface, pipeline, dependencies, or structure changes.
