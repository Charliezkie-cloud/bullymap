# Testing

## Current Status

- There is no test project yet. When tests are introduced, create a test project in the solution and run `dotnet test`.

## Testing Rules

- Test endpoint contracts, validation, and expected failure paths, not only successful responses.
- Keep tests independent and deterministic; do not depend on production databases or external services.
- Use descriptive test names that state the expected behavior, and fix compiler warnings instead of ignoring them.

## Related Documentation

- [Documentation index](README.md)
- [Commands](COMMANDS.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md)
