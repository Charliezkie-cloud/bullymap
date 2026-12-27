# Bully Map Backend Documentation

This directory is the official reference documentation for the Bully Map backend API. It covers the current API surface, the target-state database design, and the engineering standards used to change the backend. For project setup and a high-level feature summary, start with the [backend README](../README.md).

Current behavior is defined by the source code, configuration, and EF Core migrations. The [Database Design](DATABASE_DESIGN.md) also defines target-state persistence and known gaps, so its planned pieces must not be mistaken for implemented behavior.

## Table of Contents

| Document | Scope |
|---|---|
| [Project Overview](PROJECT_OVERVIEW.md) | Framework, current capabilities, dependencies, and the primary external reference |
| [Project Structure](PROJECT_STRUCTURE.md) | Folder and file map plus structural guardrails |
| [Commands](COMMANDS.md) | Build, run, format, EF Core inspection, local conventions, and verification expectations |
| [Database Design](DATABASE_DESIGN.md) | Target-state schema, relationships, invariants, review workflow, Flutter client mapping, implementation status, and known gaps |
| [API Endpoints](API_ENDPOINTS.md) | Current HTTP routes, request behavior, status codes, and response contracts |
| [Image Storage](IMAGE_STORAGE.md) | Current S3 and CloudFront logo flow, image rules, configuration, lifecycle, and limitations |
| [Authorization](AUTHORIZATION.md) | Role policies, ownership checks, service-level enforcement, and public identifier rules |
| [Authentication](AUTHENTICATION.md) | Registration, login, password hashing, JWT configuration, and input validation |
| [Request Pipeline](REQUEST_PIPELINE.md) | Middleware and service registration order plus pipeline composition rules |
| [Code Style](CODE_STYLE.md) | Namespace, formatting, file, DTO, naming, nullable, and language conventions |
| [Control Flow](CONTROL_FLOW.md) | Guard clauses, branching, iteration, exception handling, and examples |
| [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md) | Controller conventions, routing, HTTP status codes, DTOs, and async work |
| [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md) | Custom middleware design and dependency lifetimes |
| [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md) | Boundary validation, error handling, secrets, logging, CORS, and rate limiting |
| [Testing](TESTING.md) | Current test status and rules for introducing tests |
| [Git and Maintenance](GIT_AND_MAINTENANCE.md) | Commit practices, ignored files, dependency cleanup, and documentation upkeep |

## Reading Paths

- **New to the backend:** Read [Project Overview](PROJECT_OVERVIEW.md), [Project Structure](PROJECT_STRUCTURE.md), [Commands](COMMANDS.md), and [Database Design](DATABASE_DESIGN.md) before making changes.
- **Changing the API:** Read [API Endpoints](API_ENDPOINTS.md), [Authorization](AUTHORIZATION.md), [Authentication](AUTHENTICATION.md), [Request Pipeline](REQUEST_PIPELINE.md), and [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md).
- **Changing images or storage:** Read [Image Storage](IMAGE_STORAGE.md), [API Endpoints](API_ENDPOINTS.md), and [Database Design](DATABASE_DESIGN.md).
- **Changing persistence:** Read [Database Design](DATABASE_DESIGN.md), including its implementation status, before changing entity models, migrations, or database-backed contracts.
- **Preparing a change:** Follow [Code Style](CODE_STYLE.md), [Control Flow](CONTROL_FLOW.md), [Middleware and Dependency Injection](MIDDLEWARE_AND_DEPENDENCY_INJECTION.md), [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md), and [Testing](TESTING.md).
- **Before committing:** Review [Git and Maintenance](GIT_AND_MAINTENANCE.md) and update any affected documentation.

## Documentation Conventions

- One topic per file, named in `UPPER_SNAKE_CASE.md` (for example, `DATABASE_DESIGN.md`).
- Each file starts with one level-one heading that names the topic and links back to this index under "Related Documentation."
- Use relative Markdown links between documents in this directory. Link to the backend README as `../README.md`.
- State whether information describes current behavior or a target design. Do not present planned endpoints, tables, or rules as implemented.
- Add every new document to the table above, and keep the one-line scope accurate.
- Keep [AGENTS.md](../AGENTS.md) as a short entrypoint for coding agents. Put detailed guidance and reference material here rather than duplicating it there.

## Source of Truth

- **Current API behavior:** source code, configuration, and migrations, with the Development OpenAPI document at `/openapi/v1.json`.
- **Target database design and known gaps:** [Database Design](DATABASE_DESIGN.md).
- **Project setup and high-level status:** [backend README](../README.md).
- **Agent workflow instructions:** [AGENTS.md](../AGENTS.md).

When behavior and documentation disagree, fix the affected document in the same change as the behavior change.

## Maintaining These Documents

- Update the relevant topic page when the API surface, request pipeline, dependencies, project structure, database schema, or engineering conventions change.
- Update [Database Design](DATABASE_DESIGN.md) when schema rules, moderation behavior, or Flutter client mapping assumptions change.
- Update the [backend README](../README.md) when the product-level feature summary or setup steps change.
- Check links and file names after adding, moving, or renaming a document.
- Keep document titles consistent with their filenames; for example, `DATABASE_DESIGN.md` starts with `# Database Design`.

## Related Resources

- [Backend README](../README.md): setup, configuration, feature summary, and project status
- [HTTP request files](../HTTP/): per-controller local requests for auth, profiles, categories, places, submissions, history, favorites, health, and the OpenAPI document
- [ASP.NET Core documentation](https://learn.microsoft.com/en-us/aspnet/core/?view=aspnetcore-11.0)
