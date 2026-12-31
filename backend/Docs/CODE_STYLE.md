# Code Style

## Namespace, Formatting, and File Rules

- Root namespace is lowercase `backend`. Use `backend.<Folder>` for folder namespaces (for example `backend.DTOs.Health`).
- Use block-scoped `namespace` declarations, not file-scoped ones.
- Use 2-space indentation and Allman braces. Match the surrounding file.
- One public type per file; name the file after the public type.
- `Program.cs` declares `backend.Program` with an explicit `Main`.

## DTO Pattern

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

## Naming and Language Rules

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
- Keep DTOs under `DTOs/<Feature>/` with a `Dto` suffix and follow the existing class-with-nullable-properties style. `<Feature>` matches the owning controller's feature folder (for example `Favorites`, `Histories`), while class and file names use the singular feature noun (`CreateFavoriteRequestDto`). Do not change existing response shapes without a concrete need.
- Record types and interfaces are fine when they have a concrete benefit; avoid introducing abstractions for their own sake.

## Related Documentation

- [Documentation index](README.md)
- [Control Flow](CONTROL_FLOW.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
- [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md)
