# API Endpoints

This page documents the current HTTP endpoints and their observable behavior. Authorization policies, ownership checks, and review transitions are described in [Authorization](AUTHORIZATION.md) and [Authentication](AUTHENTICATION.md).

## Health

- `GET /api/health` → `200 OK` with body `{"status":"Ok"}`, produced from `HealthResponseDto`.

## Authentication

- `POST /api/auth/register` → `201 Created` with a JWT and the new user/profile. `confirmPassword` must exactly match `password`. Validation failures return `400` under the relevant field, including `confirmPassword`, and an active duplicate email returns `409`.
- `POST /api/auth/login` → `200 OK` with the same JWT response shape; missing fields return `400`, bad or deleted credentials return one generic `401`.

## Profiles

- `GET /api/profiles` → `200 OK` with active profiles ordered by last name, then first name, then user public ID. Members receive only their own profile; Admins receive every active profile.
- `GET /api/profiles/{userPublicId}` → `200 OK` for an Admin or the profile's owner. A Member requesting another user's profile receives `404`. Soft-deleted accounts return `404`.
- `POST /api/profiles` → `201 Created` for an Admin, creating a `User` and its `Profile` in one save. The new account always has the `Member` role and a new UUIDv7 public ID. Validation failures return `400`, and an active duplicate email returns `409`.
- `PUT /api/profiles/{userPublicId}` → `200 OK` for an Admin or the profile's owner. The request replaces the mutable profile fields: `firstName` and `lastName` are required, and a null `middleName`, `suffix`, `birthDate`, `phone`, or `location` clears it. Optional `email` and `newPassword` change the account credentials when supplied and are preserved when omitted; email is case-folded and must remain unique among active accounts. A Member changing the password must supply the matching `currentPassword`; an Admin may reset a password without it. Supplying `currentPassword` without `newPassword` returns `400`, and `Role` is not editable here. Returns `400` for validation or a missing or incorrect current password, `404` when the account is absent, soft-deleted, or belongs to another user for a Member, and `409` for a duplicate email or concurrent change. Existing access tokens stay valid after an email or password change; the next login uses the new credentials.
- `DELETE /api/profiles/{userPublicId}` → `204 No Content` for an Admin or the profile's owner. Soft-deletes the account by setting `Users.DeletedAt`, which stops login and hides the profile while retaining the profile row; the email becomes available to a new registration. A Member targeting another user's profile receives `404`. Returns `404` when absent or already deleted, and `409` for concurrent changes.

## Categories

- `GET /api/categories` → `200 OK` with active categories ordered by `SortOrder`, then `Name`, then `Code`. `includeInactive=true` includes inactive categories. Both Members and Admins can read.
- `GET /api/categories/{code}` → `200 OK` for a category in any active state, or `404`. Both Members and Admins can read.
- `POST /api/categories` → `201 Created` for an Admin, with validation failures returning `400` and duplicate codes returning `409`.
- `PUT /api/categories/{code}` → `200 OK` for an Admin; `400` for validation, `404` when absent, and `409` for save conflicts. `Code` is immutable; update requests contain only mutable fields.
- `DELETE /api/categories/{code}` → `204 No Content` for an unreferenced category, `404` when absent, and `409` when a place or submission references it. Deactivate referenced categories instead.

## Places

- `GET /api/places` → `200 OK` with live places ordered by `Name`, then `PublicId`. Every place includes a nullable `logoUrl` resolved from its stored object key. Both Members and Admins can read.
- `GET /api/places/{publicId}` → `200 OK` for a live place, or `404` when absent or soft-deleted. Both Members and Admins can read.
- `POST /api/places` → `201 Created` for an Admin. Both `application/json` and `multipart/form-data` are accepted: JSON keeps its existing body, while multipart uses the same field names as form fields plus an optional image part named `file`. A supplied logo is sanitized and stored, and the response includes its `logoUrl`. Validation failures return `400`, an unsupported image returns `400` under `file`, an oversized request returns `413`, a concurrently removed referenced record returns `409`, and S3 failure returns `503`. `OwnerUserId` is optional.
- `PUT /api/places/{publicId}` → `200 OK` for an Admin with the full set of mutable fields. Both content types above are accepted. Supplying a file replaces the logo; omitting it preserves the current logo. Returns `400` for validation or an invalid image, `404` when absent or soft-deleted, `409` for concurrency or referenced-record removal conflicts, `413` for an oversized request, and `503` for storage failure. Supplying `OwnerUserId` changes ownership; omitting it or sending null preserves the current owner.
- `DELETE /api/places/{publicId}/logo` → `204 No Content` for an Admin. Removes the current logo when present, is a no-op when it is already absent, and deletes the old object if no other row references it. Returns `404` when absent or soft-deleted and `409` for concurrent changes.
- `DELETE /api/places/{publicId}` → `204 No Content` for an Admin; soft-deletes the place so favorites, histories, and submissions retain their references. The logo key and object are retained for restoration. Returns `404` when absent or already deleted, and `409` for concurrent changes.

## Place Submissions

- `GET /api/place-submissions` → `200 OK` with submissions ordered by `CreatedAt` descending, then `PublicId` descending. Members receive only their own submissions; Admins receive all submissions. Every response includes a nullable `logoUrl`.
- `GET /api/place-submissions/{publicId}` → `200 OK` for an Admin or the submitter. A Member requesting another user's submission receives `404` so its existence is not revealed.
- `POST /api/place-submissions` → `201 Created` for a Member or Admin. Both `application/json` and `multipart/form-data` are accepted; multipart uses the existing field names plus an optional image part named `file`. A supplied logo is sanitized and stored, and the response includes its `logoUrl`. The authenticated caller is the submitter, `Status` starts as `PENDING`, and the server generates a UUIDv7. A new listing has no `PlacePublicId`; an edit must target a live place. Members may target only places they own, while Admins may target any live place. Validation failures return `400`, an unsupported image returns `400` under `file`, an oversized request returns `413`, a non-owned Member target returns `403`, a referenced record removed concurrently returns `409`, a place that already has a pending submission returns `409`, and S3 failure returns `503`.
- `PUT /api/place-submissions/{publicId}` → `200 OK` for an Admin or the submitter with the full set of mutable submission content. Both content types above are accepted; a supplied file replaces the staged logo and omitting it preserves the current one. Members may update only their own pending submissions; a Member requesting another user's submission receives `404`, and a Member updating a non-pending submission receives `409`. Admins may update any submission in any status. Target place, submitter, status, and review data are preserved. Returns `400` for validation or an invalid image, `404` when absent, `409` for concurrency or a concurrently removed category, `413` for an oversized request, and `503` for storage failure. An inactive category is accepted only when it is the submission's current category. Changing an approved submission's logo does not change the published place.
- `DELETE /api/place-submissions/{publicId}/logo` → `204 No Content` for an Admin or the submitter. Members may remove only from their own pending submission; an Admin may remove from any status. A Member requesting another user's submission receives `404`, and a Member targeting a non-pending submission receives `409`. The submission's unreferenced object is deleted. Removing an already-absent staged logo is a no-op after those checks.
- `POST /api/place-submissions/{publicId}/approve` → `200 OK` for an Admin with the reviewed submission. Pending and rejected submissions can be approved. Approving a new listing creates a live `Place` with the submitter as owner and fills the submission's `PlaceId`; re-approving a previously approved new listing clears `Places.DeletedAt` on its existing place and re-applies the submission values; approving an edit updates the target live `Place`. A submitted logo is copied to a new place-owned key and applied to the place; a new listing with no logo has no place logo, and an edit with no submitted logo preserves the place's current logo. The submission retains its own logo object. Re-approval of a rejected edit requires its target place to still be live. Both actions happen in one transaction; approval requires the submission category to be active, except that an edit may retain the target place's current inactive category. `IsNewListing` is set when the submission is created and preserved through review. Returns `404` when absent, `409` when the status is neither pending nor rejected, the target place was removed, the category is inactive, or a concurrency or referenced-record conflict occurs, and `503` when S3 cannot copy the logo.
- `POST /api/place-submissions/{publicId}/reject` → `200 OK` for an Admin with a required `rejectionReason` (at most 1000 characters). Pending and approved submissions can be rejected. Rejecting an approved submission sets `Places.DeletedAt` on its place, but only when `IsNewListing` is true; rejecting an approved edit returns `409`. Rejection records the reviewer, time, and reason and otherwise leaves places and logo objects unchanged. Returns `400` for a missing or invalid reason, `404` when absent, and `409` when the status is neither pending nor approved, for an approved edit, or for concurrency or referenced-record conflicts.
- `DELETE /api/place-submissions/{publicId}` → `204 No Content` for an Admin or the submitter. A Member requesting deletion of another user's submission receives `404`. Deletion is physical, permitted in any status, leaves the target place unchanged, and deletes the submission's own unreferenced logo object. Returns `404` when absent and `409` for concurrent changes.

## History

- `GET /api/history` → `200 OK` with viewed places ordered by `LastViewedAt` descending. Members receive only their own rows; Admins receive all rows. `includeDeleted=true` includes view tombstones. Rows whose place is soft-deleted are omitted. Both Members and Admins can read.
- `GET /api/history/{userPublicId}/{placePublicId}` → `200 OK` for an Admin or the row's owner. A Member requesting another user's row receives `404`. `includeDeleted=true` includes a view tombstone. Rows whose place is soft-deleted return `404`.
- `POST /api/history` → `201 Created` for a new or cleared row and `200 OK` when an existing active row records another view. The body has `placePublicId` and an optional `userPublicId`. Members record only for their own account; Admins may target another active user. Recording another view updates `LastViewedAt`, increments `ViewCount`, and preserves `FirstViewedAt`. Recording a cleared row starts a fresh entry with `FirstViewedAt` and `LastViewedAt` at the current time, `ViewCount` at 1, and `DeletedAt` cleared.
- `PUT /api/history/{userPublicId}/{placePublicId}` → `200 OK` for an Admin with required `firstViewedAt`, `lastViewedAt`, and `viewCount`. `firstViewedAt` must not be after `lastViewedAt`, and `viewCount` must be at least 1. Optional `isDeleted` restores or soft-deletes the row. The pair `(UserId, PlaceId)` and `UpdatedAt` are server-controlled. Returns `400` for validation, `404` when the row or place is unavailable, and `409` for concurrency or referenced-record conflicts.
- `DELETE /api/history/{userPublicId}/{placePublicId}` → `204 No Content` for an Admin; soft-deletes one active row even when its place is already soft-deleted. Returns `404` when absent or already deleted, and `409` for concurrent changes.
- `DELETE /api/history` → `204 No Content` for a Member or Admin; soft-deletes every active history row for the caller and leaves other users' rows untouched. Clearing an empty history also returns `204`.

## Favorites

- `GET /api/favorites` → `200 OK` with favorites ordered by `CreatedAt` descending, then place and user public IDs. Members receive only their own rows; Admins receive all rows. `includeDeleted=true` includes favorite tombstones. Rows whose place is soft-deleted are omitted. Both Members and Admins can read.
- `GET /api/favorites/{userPublicId}/{placePublicId}` → `200 OK` for an Admin or the row's owner. A Member requesting another user's row receives `404`. `includeDeleted=true` includes a favorite tombstone. Rows whose place is soft-deleted return `404`.
- `POST /api/favorites` → `201 Created` for a new or restored favorite and `200 OK` for an already-active favorite. The body has `placePublicId` and an optional `userPublicId`. Members save only for their own account; Admins may target another active user. Saving an active favorite again is idempotent and preserves its timestamps. Restoring a removed favorite resets `CreatedAt`, sets `UpdatedAt` to now, and clears `DeletedAt`. The place must be live. A Member targeting another account receives `403`, and validation failures return `400`.
- `PUT /api/favorites/{userPublicId}/{placePublicId}` → `200 OK` with required `isDeleted`. A Member may toggle only their own row; an Admin may toggle any row. `isDeleted=true` sets `DeletedAt` when needed, while `isDeleted=false` restores the row. The place must be live. Restoring preserves `CreatedAt`; every update refreshes `UpdatedAt`. A Member requesting another user's row receives `404`; the endpoint returns `400` for a missing flag and `404` when the row or place is unavailable.
- `DELETE /api/favorites/{userPublicId}/{placePublicId}` → `204 No Content` for a Member's own row or any row for an Admin; soft-deletes one active favorite even when its place is soft-deleted. A Member requesting another user's row receives `404`. Returns `404` when absent or already deleted and `409` for concurrent changes.
- `DELETE /api/favorites` → `204 No Content` for a Member or Admin; soft-deletes every active favorite for the caller and leaves other users' rows untouched. Clearing an empty favorites list also returns `204`.

## API Surface Notes

- OpenAPI document: `/openapi/v1.json`. `AddOpenApi()` is registered always; `MapOpenApi()` and the document endpoint exist only in Development. There is no Swagger UI.
- The health endpoint is a normal controller action. It is not ASP.NET Core Health Checks; `AddHealthChecks()` and `MapHealthChecks()` are not used.
- Create and update routes select JSON or multipart by `Content-Type`. Multipart accepts one optional file part named `file`; a logo can be only JPEG, PNG, or WebP up to 5 MiB. JSON requests preserve an existing logo and cannot upload one. See [Image Storage](IMAGE_STORAGE.md) for processing, safe deletion, and AWS setup.
- Logo responses expose `logoUrl`, never the raw storage key. The upload/file parts have no client-supplied key field.
- The [HTTP/](../HTTP/) folder contains one `.http` file per controller (`Auth.http`, `Profiles.http`, `Categories.http`, `Places.http`, `PlaceSubmissions.http`, `History.http`, `Favorites.http`, and `Health.http`) plus `OpenApi.http` for the document endpoint. The obsolete `/weatherforecast/` template request was not carried over. Each file declares the variables it uses, and the logo examples reference the sample image relative to the HTTP file.

## Related Documentation

- [Documentation index](README.md)
- [Authorization](AUTHORIZATION.md)
- [Authentication](AUTHENTICATION.md)
- [Image Storage](IMAGE_STORAGE.md)
- [Request Pipeline](REQUEST_PIPELINE.md)
- [Controllers, DTOs, and HTTP](CONTROLLERS_DTOS_AND_HTTP.md)
