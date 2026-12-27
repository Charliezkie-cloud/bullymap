# AGENTS.md

Guidance for AI coding agents and contributors working on the Bully Map backend API.

## Official Documentation

The official backend documentation is in [Docs/README.md](Docs/README.md). The reference sections that used to live in this file have moved there as focused topic pages. Use the index as the starting point rather than duplicating those pages here.

## Required Reading

- **All work:** [Project Overview](Docs/PROJECT_OVERVIEW.md), [Project Structure](Docs/PROJECT_STRUCTURE.md), and [Commands](Docs/COMMANDS.md)
- **API and security:** [API Endpoints](Docs/API_ENDPOINTS.md), [Authorization](Docs/AUTHORIZATION.md), [Authentication](Docs/AUTHENTICATION.md), and [Request Pipeline](Docs/REQUEST_PIPELINE.md)
- **Images and storage:** [Image Storage](Docs/IMAGE_STORAGE.md) before changing uploads, S3 access, or image handling
- **Persistence:** [Database Design](Docs/DATABASE_DESIGN.md), including its Implementation Status and Guardrails section; treat the design as target state until the code confirms otherwise
- **Engineering standards:** [Code Style](Docs/CODE_STYLE.md), [Control Flow](Docs/CONTROL_FLOW.md), [Controllers, DTOs, and HTTP](Docs/CONTROLLERS_DTOS_AND_HTTP.md), [Middleware and Dependency Injection](Docs/MIDDLEWARE_AND_DEPENDENCY_INJECTION.md), [Validation, Errors, Security, and Configuration](Docs/VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md), [Testing](Docs/TESTING.md), and [Git and Maintenance](Docs/GIT_AND_MAINTENANCE.md)

## Agent Expectations

- Treat source code, configuration, and migrations as the source of truth for current behavior. Do not describe planned database features as implemented.
- Build after every code change, and exercise changed endpoints with the request files under `HTTP/` or an HTTP client.
- Do not run a repo-wide format for an unrelated change. There is no `.editorconfig`, and existing code uses 2-space indentation.
- Automated tests live in `backend.Tests` (`dotnet test` from `backend`). Use the fake `IImageStorage` and in-memory data for new tests; do not require live AWS or SQL Server.
- Update the affected pages under `Docs/` whenever the API surface, pipeline, dependencies, structure, schema, or conventions change. Add or rename documents in the [documentation index](Docs/README.md).
- Never commit secrets, local user files, or build output.
- Keep this file as a short entrypoint for coding agents; put detailed reference content in `Docs/`.
