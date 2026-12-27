# Commands

Run these commands from the `backend` directory.

## Build, Run, and Format

- Build: `dotnet build` (equivalent: `dotnet build backend.slnx`)
- Test: `dotnet test` (the solution includes `backend.Tests`; tests use fake storage and in-memory data)
- Run with the HTTP profile: `dotnet run --launch-profile http` (http://localhost:5194)
- Run with the HTTPS profile: `dotnet run --launch-profile https` (https://localhost:7052, http://localhost:5194)
- Set the JWT signing key before running: `$env:Jwt__SigningKey='<at least 32 bytes>'`. It is required but never committed.
- Set the required storage settings before running: `$env:AWS__Region='<region>'`, `$env:Storage__Bucket='<bucket>'`, and `$env:Storage__PublicBaseUrl='https://<cloudfront-domain>'`. Use `$env:AWS__Profile='<profile>'` locally if needed; do not commit credentials. See [Image Storage](IMAGE_STORAGE.md).
- Format: `dotnet format`; verify only: `dotnet format --verify-no-changes`
- Inspect the EF model in Development: `$env:ASPNETCORE_ENVIRONMENT='Development'; dotnet ef dbcontext info`

## Local Conventions

- There is no `.editorconfig`. Existing files use 2-space indentation, and formatter defaults may not match that style. Match the surrounding style by hand and do not run a repo-wide format as part of an unrelated change.
- `backend.Tests` is the automated test project. Add tests for new endpoint contracts, validation, authorization, and failure paths; see [Testing](TESTING.md).

Build after every code change, and exercise changed endpoints with the request files under `HTTP/` or an HTTP client.

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Image Storage](IMAGE_STORAGE.md)
- [Testing](TESTING.md)
