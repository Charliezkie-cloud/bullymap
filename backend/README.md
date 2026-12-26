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

Bully Map is a mobile navigation app for iOS and Android where the voice guidance bullies you in English, Tagalog, and Cebuano. The Flutter client keeps its data on the device today. This backend is the server-side home for accounts, categories, places, business submissions, favorites, and viewed-place history.

Accounts and sign-in are live. So are categories, places, business submissions, viewed-place history, and favorites: signed-in users can browse, save and remove their own favorites, record views, and clear their own history; admins can manage the catalog, review submissions, manage history, and manage every user's favorites. Image uploads and syncing with the mobile app are still to come. The official backend documentation starts at [Docs/README.md](Docs/README.md); the full database design, including what is still planned, is in [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md).

This project is client work. The source code is closed.

## Features

- Create an account and sign in with an email and password
- Browse categories and places as a signed-in user
- Save, read, restore, and remove favorite places
- Clear your own favorites
- Admins can manage every user's favorites
- Manage categories and catalog places as an admin
- Submit a new business, or a correction to a business you own, for review
- Edit or delete a pending submission of your own
- Admins can see and manage every submission
- Admins can approve a submission or reject it with a reason
- Record and read viewed-place history, and clear your own history
- Admins can manage every user's history
- Soft delete places so favorites, history, and submissions keep their links
- OpenAPI document available while developing

## Who Can Do What

| Action | Member | Admin |
|---|---|---|
| Browse categories and places | Yes | Yes |
| Manage categories and catalog places | No | Yes |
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

Submissions start as pending and stay out of the live listings until an admin approves them. Approval publishes a new business or applies the proposed edit; rejection records the reason and leaves the place as it was.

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

Spatial data for place locations uses NetTopologySuite. There is no test project yet.

## Project Structure

```
Program.cs                Starts the app and wires up services and routing
Controllers/              API endpoints
Authorization/            Access policy names
DTOs/                     Request and response shapes, grouped by feature
Data/                     Database context and entity configurations
Middleware/               Custom request middleware
Models/                   Entities and enums for the database design
Services/                 Business logic for auth, categories, places, submissions, history, and favorites
Properties/               Local launch profiles
Docs/                     Official backend documentation
Migrations/               Database schema changes
appsettings.json          Base configuration
appsettings.Development.json  Development settings
backend.http              Ready-made requests for local testing
backend.csproj            Project and package references
backend.slnx              Solution file
```

## Getting Started

Access to this repository is restricted to the client and authorized developers.

### Prerequisites

- .NET 11 SDK
- SQL Server, with the development settings pointing at a local instance
- A JWT signing key of at least 32 bytes

### Setup

1. Clone the repository.
2. Build the project:
   ```bash
   dotnet build
   ```
3. Run the API with the HTTP profile:
   ```bash
   dotnet run --launch-profile http
   ```
4. Open `http://localhost:5194/api/health` to confirm it is running. The `backend.http` file has example requests for auth, categories, places, submissions, history, and favorites.

The HTTPS profile runs on `https://localhost:7052` and also listens on `http://localhost:5194`.

## Configuration

The API needs a database connection and a JWT signing key. Do not commit secrets to the repository.

The development connection string in `appsettings.Development.json` points at a local SQL Server database called `BullyMapDevDb`. Adjust it for your machine, and keep real credentials in environment variables or user secrets.

The JWT signing key is required at startup. The local launch profiles include a throwaway key so development works out of the box; never use it anywhere else. For your own environment, set `Jwt__SigningKey` through environment variables or user secrets. The key must be at least 32 bytes.

## Data and Moderation

The database is designed around accounts, not the device. Each signed-in user has one profile and owns their own favorites and viewed-place history. A user's email is their account email and profile email in one.

Categories are reference data managed by admins. Each has a stable code, a display name, an icon key, and a sort order. Admins can rename and reorder them, but the code never changes. Categories in use are deactivated instead of deleted.

Places are either admin-managed catalog entries or businesses owned by a user. Removing a place is a soft delete: it disappears from listings while favorites, history, and submissions keep their references.

Business submissions hold proposed changes. A pending submission does not appear on the map and does not change the live place. A user can submit a new business or propose an edit to a place they own, and can revise their own pending submission. Admins can submit against any live place. Only one pending edit per place is allowed.

Admins review pending submissions. Approving a new listing creates the live place with the submitter as its owner; approving an edit updates the existing place. Rejecting a submission records a reason and leaves the place unchanged. Once a submission is approved or rejected, it can no longer be edited, and a corrected submission must be created instead.

History rows record when a place was viewed, not completed navigation trips. Recording a view for an existing row updates the last-viewed time and increments the view count; clearing history soft-deletes the user's rows. Admins can manage every user's history.

Favorites attach a user to a live place by their pair of public IDs. Saving an active favorite is idempotent. Removing a favorite sets a tombstone, and an update can restore or tombstone it; clearing favorites affects only the caller's account. Favorites for soft-deleted places are unavailable.

Public identifiers are UUIDv7, generated by the API. Internal numeric IDs stay inside the database. The full schema, approval workflow, and the list of known gaps are in [Docs/DATABASE_DESIGN.md](Docs/DATABASE_DESIGN.md).

## Project Status

Status: In development.

Accounts, categories, places, place submissions, admin review, history, and favorites work end to end. Image uploads, email verification, password recovery, refresh tokens, category seed data, and client sync are still to come. There is no automated test project yet.

## License

Proprietary. This is client work and the source code is closed. All rights reserved. Copying, distribution, or use without written permission from the owner is not allowed.
