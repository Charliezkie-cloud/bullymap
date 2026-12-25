# Authorization

Authorization combines JWT role policies with ownership, status, and transition checks inside application services. Passing a role policy does not by itself make every operation on a resource valid.

## Authorization Policies

- `CategoriesRead` permits `Member` and `Admin` and protects both category GET actions. `CategoriesManage` permits only `Admin` and protects POST, PUT, and DELETE.
- `PlacesRead` permits `Member` and `Admin` and protects both place GET actions. `PlacesManage` permits only `Admin` and protects POST, PUT, and DELETE.
- `PlaceSubmissionsRead`, `PlaceSubmissionsCreate`, `PlaceSubmissionsUpdate`, and `PlaceSubmissionsDelete` permit `Member` and `Admin`. `PlaceSubmissionsReview` permits only `Admin` and protects approve and reject. Member ownership, pending-status, and review-transition restrictions are enforced in `PlaceSubmissionService`, not by the role policies alone.
- `HistoryRead`, `HistoryCreate`, and `HistoryClear` permit `Member` and `Admin`. `HistoryUpdate` and `HistoryDelete` permit only `Admin` and protect the Admin-only history mutations. Member ownership is enforced in `HistoryService`, not by the role policies alone, so a Member reading another user's row receives `404`.
- The policies are registered in `Program.cs` and applied per action with `[Authorize(Policy = ...)]`; `CategoryPolicies`, `PlacePolicies`, `PlaceSubmissionPolicies`, and `HistoryPolicies` hold the names. A missing token returns `401`, a Member attempting a review action returns `403`, and a Member reading, updating, or deleting another user's submission receives `404`.

## Service-Level Enforcement and Contracts

- `PlaceSubmissionService` owns submission validation, public-ID resolution, role-scoped reads, submitter and target-place checks, pending-submission enforcement, CRUD persistence, review transitions, and conflict translation. Approvals and rejections resolve the reviewer, enforce the allowed status transitions, and rely on the submission and place `RowVersion` values to reject concurrent reviews. The persisted `IsNewListing` flag distinguishes submissions that created their place from edits, so only the former can be rejected after approval. Admin reads include every user's submissions; Member reads are filtered by the JWT `sub` public ID. Responses expose the submission and target-place public UUIDs, the submitter and reviewer as public UUIDs, and status as `PENDING`, `APPROVED`, or `REJECTED`, never internal numeric IDs.
- Submission request and response contracts exclude logo keys and review mutations; review state changes only through the Admin review actions. Updates replace proposed business content only. Members may update their own pending submissions in place; corrections to approved or rejected submissions require creating a new submission.
- `HistoryService` owns history record, read, update, delete, and clear behavior. History rows use the composite key `(UserId, PlaceId)` with no separate public ID, exposed through the user and place public UUIDs. Members record and read only their own rows and can clear their own history; Admins can record for any active user and read, update, or delete any row. Responses project the live place's display fields and expose the category code and owner public UUID, never internal numeric IDs. Soft-deleted places make their history rows unavailable; `DeletedAt` rows are tombstones hidden unless `includeDeleted=true` is requested. Recording a cleared or newly created row starts with `ViewCount = 1`, while recording an active row increments the count.
- `CategoryService` owns category validation, ordering, CRUD persistence, and conflict translation. Responses use DTOs and expose `Code` as the identifier, never the internal numeric `Id`.
- Category codes are immutable uppercase ASCII tokens. Names are display text. Deactivation is used instead of deleting referenced categories, and category deletion checks both places and submissions.
- `PlaceService` owns place validation, category and owner resolution, live-row filtering, CRUD persistence, and conflict translation. Responses expose the UUIDv7 `PublicId`, category code, contact fields, and owner as the user's public UUID, never internal numeric IDs. Creates without `OwnerUserId` are admin-managed catalog places. On update, a supplied owner must be an active user; omitting it or sending null preserves the current owner. Updates never clear ownership, and deletes preserve it.
- Place request and response contracts exclude logo keys. Logos need an upload pipeline and URL resolution that do not exist yet; an existing place's logo key is preserved across updates. Deletes are soft deletes, leave referenced favorites, histories, and submissions intact, and exclude the row from subsequent reads.

## Related Documentation

- [Documentation index](README.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Authentication](AUTHENTICATION.md)
- [Request Pipeline](REQUEST_PIPELINE.md)
- [Database Design](DATABASE_DESIGN.md)
