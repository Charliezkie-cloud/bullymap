# Commands

Run these commands from the `backend` directory.

## Build, Run, and Format

- Build: `dotnet build` (equivalent: `dotnet build backend.slnx`)
- Run with the HTTP profile: `dotnet run --launch-profile http` (http://localhost:5194)
- Run with the HTTPS profile: `dotnet run --launch-profile https` (https://localhost:7052, http://localhost:5194)
- Set the JWT signing key before running: `$env:Jwt__SigningKey='<at least 32 bytes>'`. It is required but never committed.
- Format: `dotnet format`; verify only: `dotnet format --verify-no-changes`
- Inspect the EF model in Development: `$env:ASPNETCORE_ENVIRONMENT='Development'; dotnet ef dbcontext info`

## Local Conventions

- There is no `.editorconfig`. Existing files use 2-space indentation, and formatter defaults may not match that style. Match the surrounding style by hand and do not run a repo-wide format as part of an unrelated change.
- There is no test project, so `dotnet test` is not a current check. Add a test project before relying on it.

Build after every code change, and exercise changed endpoints with `backend.http` or an HTTP client.

## Related Documentation

- [Documentation index](README.md)
- [Project Overview](PROJECT_OVERVIEW.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Testing](TESTING.md)
