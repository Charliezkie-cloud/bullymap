# Bully Map Backend

Server-side API and database for the Bully Map mobile navigation app.

## Table of Contents

- [About](#about)
- [Features](#features)
- [Who Can Do What](#who-can-do-what)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Data and Moderation](#data-and-moderation)
- [Project Status](#project-status)
- [License](#license)

## About

Bully Map is a mobile navigation app for iOS and Android where the voice guidance bullies you in English, Tagalog, and Cebuano. The Flutter client keeps its data on the device today. This backend is the server-side home for accounts, profiles, categories, places, business submissions, favorites, and viewed-place history.

Accounts and sign-in are live. So are profiles, categories, places, business submissions, viewed-place history, and favorites: signed-in users can browse, manage their own profile and account email/password, save and remove their own favorites, record views, and clear their own history; admins can manage the catalog, profiles, review submissions, manage history, and manage every user's favorites. Place and submission logos can be uploaded through the API to private S3 storage and are returned as CloudFront URLs. Upload UI and syncing with the mobile app are still to come. The official backend documentation starts at [Docs/README.md](Docs/README.md); the full database design, including what is still planned, is in [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md).

This project is client work. The source code is closed.

## Features

- Create an account and sign in with an email and password
- Read and update your own profile, including your account email and password
- Soft delete your own account
- Admins can create, read, update, and delete profiles
- Browse categories and places as a signed-in user
- Save, read, restore, and remove favorite places
- Clear your own favorites
- Admins can manage every user's favorites
- Manage categories and catalog places as an admin
- Submit a new business, or a correction to a business you own, for review
- Attach an optional JPEG, PNG, or WebP logo when creating or updating a place or submission
- Remove a place or submission logo without replacing it
- Edit or delete a pending submission of your own
- Admins can see and manage every submission
- Admins can approve a submission or reject it with a reason
- Admins can manage place logos; approved submissions copy their logo to the place
- Record and read viewed-place history, and clear your own history
- Admins can manage every user's history
- Soft delete places so favorites, history, and submissions keep their links
- OpenAPI document available while developing

## Who Can Do What

| Action | Member | Admin |
|---|---|---|
| Read a profile | Own account | All accounts |
| Update a profile, email, and password | Own account | Any account |
| Create a profile and account | No | Yes |
| Delete an account (soft delete) | Own account | Any account |
| Browse categories and places | Yes | Yes |
| Manage categories and catalog places | No | Yes |
| Upload or remove a place logo | No | Yes |
| Upload or remove a submission logo | Own pending submission | Any submission |
| Submit a business or correction | Yes | Yes |
| View and edit own submissions | Yes | Yes |
| View and manage all submissions | No | Yes |
| Review submissions (approve or reject) | No | Yes |
| Save a favorite | Own account | Any account |
| Read favorites | Own account | All accounts |
| Update a favorite | Own account | Any account |
| Delete a favorite | Own account | Any account |
| Clear favorites | Own favorites | Own favorites |
| Record a viewed place | Own account | Any account |
| Read viewed-place history | Own account | All accounts |
| Update or delete one history row | No | Yes |
| Clear history | Own history | Own history |

Submissions start as pending and stay out of the live listings until an admin approves them. Approval publishes a new business or applies the proposed edit; rejection records the reason and leaves the place as it was. A submitted logo is copied onto the place on approval. A new listing without a logo has none, while an edit without a new logo keeps the place's existing logo.

Favorites are soft-deleted so other devices can observe removals. Updating a favorite toggles its tombstone, and clearing favorites affects only the caller's own rows.

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | ASP.NET Core Web API |
| Language | C# |
| Runtime | .NET 11 |
| Database | SQL Server with Entity Framework Core |
| Authentication | JWT bearer tokens |
| API docs | OpenAPI (development only) |
| Image storage | Amazon S3 and CloudFront with Origin Access Control |
| Image processing | SkiaSharp |
| Tests | xUnit with in-memory data and fake storage |

Spatial data for place locations uses NetTopologySuite. Automated tests live in the separate `backend.Tests` project and do not require AWS or SQL Server.

## Project Structure

```
Program.cs                Starts the app and wires up services and routing
Controllers/              API endpoints
Authorization/            Access policy names
DTOs/                     Request and response shapes, grouped by feature
Data/                     Database context and entity configurations
Middleware/               Custom request middleware
Models/                   Entities and enums for the database design
Services/                 Application logic, S3 storage, and image validation, grouped by feature (Auth, Categories, History, ImageStorage, Places, PlaceSubmissions, Profiles, UserFavorites)
Properties/               Local launch profiles
Docs/                     Official backend documentation
Migrations/               Database schema changes
appsettings.json          Base configuration
appsettings.Development.json  Development settings
HTTP/                     Per-controller .http request files for local testing
backend.csproj            Project and package references
backend.slnx              Solution file
../backend.Tests/         Automated tests with fake storage and in-memory data
```

## Getting Started

Access to this repository is restricted to the client and authorized developers.

### Prerequisites

- .NET 11 SDK
- SQL Server, with the development settings pointing at a local instance
- A JWT signing key of at least 32 bytes
- An S3 bucket, a CloudFront distribution with Origin Access Control, and AWS credentials with permission to manage objects in the bucket

### Setup

1. Clone the repository.
2. Set the required storage settings described below. The application fails at startup when they are missing.
3. Build the project:
   ```bash
   dotnet build
   ```
4. Run the API with the HTTP profile:
   ```bash
   dotnet run --launch-profile http
   ```
5. Open `http://localhost:5194/api/health` to confirm it is running. The `HTTP/` folder has per-controller example requests for auth, profiles, categories, places, submissions (including logos), history, favorites, health, and the OpenAPI document. Run the tests with `dotnet test`; they do not need AWS or SQL Server.

The HTTPS profile runs on `https://localhost:7052` and also listens on `http://localhost:5194`.

## Configuration

The API needs a database connection, a JWT signing key, and S3/CloudFront storage settings. Do not commit secrets to the repository. See [Docs/IMAGE_STORAGE.md](Docs/IMAGE_STORAGE.md) for the required bucket, IAM, and CloudFront setup.

The development connection string in `appsettings.Development.json` points at a local SQL Server database called `BullyMapDevDb`. Adjust it for your machine, and keep real credentials in environment variables or user secrets.

The JWT signing key is required at startup. The local launch profiles include a throwaway key so development works out of the box; never use it anywhere else. For your own environment, set `Jwt__SigningKey` through environment variables or user secrets. The key must be at least 32 bytes.

`AWS__Region`, `Storage__Bucket`, and `Storage__PublicBaseUrl` are required for startup. The public base URL must be the absolute HTTPS CloudFront domain. AWS credentials come from the SDK default credential chain; use `AWS__Profile` for a local named profile. Never put access keys in `appsettings` or source control. The API accepts JPEG, PNG, and WebP logos up to 5 MiB, strips metadata, and serves them through CloudFront.

## Data and Moderation

The database is designed around accounts, not the device. Each signed-in user has one profile and owns their own favorites and viewed-place history. A user's email is their account email and profile email in one.

Profiles are addressed by the user's public ID. Members can read, update, and soft delete only their own profile and account; admins have full CRUD access. Updating a profile also changes the account email and password when those optional fields are supplied: a member changing the password must confirm the current one, while an admin can reset it. Deleting an account sets `Users.DeletedAt`, which stops login and hides the profile while retaining the profile row.

Categories are reference data managed by admins. Each has a stable code, a display name, an icon key, and a sort order. Admins can rename and reorder them, but the code never changes. Categories in use are deactivated instead of deleted.

Places are either admin-managed catalog entries or businesses owned by a user. Removing a place is a soft delete: it disappears from listings while favorites, history, and submissions keep their references.

Business submissions hold proposed changes. A pending submission does not appear on the map and does not change the live place. A user can submit a new business or propose an edit to a place they own, and can revise their own pending submission. Admins can submit against any live place. Only one pending edit per place is allowed.

Admins review pending submissions. Approving a new listing creates the live place with the submitter as its owner; approving an edit updates the existing place. Rejecting a submission records a reason and leaves the place unchanged. Members cannot edit a submission once it is approved or rejected and must create a corrected submission. Approval copies a submitted logo to the place; an edit without a new logo keeps the place's current logo.

Logos are optional image files sent in the create or update request. They are re-encoded without metadata before being stored, and the API returns only a resolved `logoUrl`. Existing JSON create/update requests still work, while multipart adds the optional `file` part. `DELETE .../logo` removes a logo. See [Docs/API_ENDPOINTS.md](Docs/API_ENDPOINTS.md) and [Docs/IMAGE_STORAGE.md](Docs/IMAGE_STORAGE.md).

History rows record when a place was viewed, not completed navigation trips. Recording a view for an existing row updates the last-viewed time and increments the view count; clearing history soft-deletes the user's rows. Admins can manage every user's history.

Favorites attach a user to a live place by their pair of public IDs. Saving an active favorite is idempotent. Removing a favorite sets a tombstone, and an update can restore or tombstone it; clearing favorites affects only the caller's account. Favorites for soft-deleted places are unavailable.

Public identifiers are UUIDv7, generated by the API. Internal numeric IDs stay inside the database. The full schema, approval workflow, and the list of known gaps are in [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md).

## Project Status

Status: In development.

Accounts, profiles, categories, places, place submissions, admin review, history, favorites, and API-managed logo uploads work end to end. The mobile client's logo upload UI and sync, email verification, password recovery, refresh tokens, and category seed data are still to come. Automated tests cover the backend, including image validation and the upload lifecycle.

## License

Proprietary. This is client work and the source code is closed. All rights reserved. Copying, distribution, or use without written permission from the owner is not allowed.
