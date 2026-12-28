# Testing

## Current Status

- `backend.Tests` is an xUnit project included in `backend.slnx`. Run it with `dotnet test` from the `backend` directory.
- Tests cover image processing, S3-facing service behavior, profile and account rules, favorite and history behaviors, and HTTP endpoint contracts. Favorite/history tests cover both live catalog places and client-supplied Mapbox snapshots. Image-processing tests use generated JPEG, PNG, and WebP content, including an EXIF-rotated fixture with EXIF/GPS metadata.
- Service and endpoint tests use a fake `IImageStorage` and in-memory EF Core data. They do not connect to SQL Server, AWS S3, or CloudFront. The endpoint host replaces the production registration with the fake storage and a test-only context that excludes the SQL Server-computed `Geo` property.
- The test host uses the real JWT and authorization pipeline for unauthenticated and forbidden checks; service tests cover ownership, profile/account, and pending-status rules. Live AWS checks are manual and are described in [Image Storage](IMAGE_STORAGE.md).

## Testing Rules

- Test endpoint contracts, validation, and expected failure paths, not only successful responses.
- Keep tests independent and deterministic; do not depend on production databases or external services.
- Use the fake storage rather than real AWS calls. New S3 behavior should remain testable through `IImageStorage`.
- Keep image fixtures small except when they are specifically testing the size or dimension limits.
- Use descriptive test names that state the expected behavior, and fix compiler warnings instead of ignoring them.

## Related Documentation

- [Documentation index](README.md)
- [Commands](COMMANDS.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md)
- [Image Storage](IMAGE_STORAGE.md)
