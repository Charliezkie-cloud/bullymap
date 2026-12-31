# Authentication

Authentication is implemented by `AuthService` and uses password credentials with HS256 JWTs. Authorization roles and ownership checks are documented separately in [Authorization](AUTHORIZATION.md).

## Implementation Rules

- `AuthService` owns registration and login, including password hashing, user/profile creation, login verification, and token issuance. `ProfileService` reuses `AccountValidation` and `PasswordHasher<User>` for Admin account creation, profile and email updates, and password changes. Controllers only map results to HTTP.
- Registration creates one `User` and one `Profile` in a single `SaveChangesAsync` call. It always assigns `Member`; roles never come from the request. Admin account creation through the profiles endpoint follows the same rule.
- Passwords are hashed with the framework `PasswordHasher<User>`. Registration requires `confirmPassword` to exactly match `password`; the confirmation is validated but never stored. Login accepts the same password without trimming and rehashes when requested.
- Tokens are HS256 JWTs with the public UUIDv7 as `sub`, plus `email`, `role`, and `jti`. They expire after the configured lifetime; there are no refresh tokens, revocation, email verification, or password recovery. Changing an email through the profile update endpoint or a password through the password endpoint does not revoke existing access tokens; the `email` claim reflects the email at token issuance.
- Access tokens are returned only in the response body. Signing keys and passwords must never be logged, committed, or returned.
- The signing key is read from `Jwt:SigningKey` through environment configuration/user secrets and must be at least 32 bytes. Issuer, audience, and access-token minutes are non-secret settings in `appsettings.json`. Startup fails when required JWT settings are invalid.
- Auth endpoints have a fixed-window limit of 10 requests per minute per connection IP.
- Account field input is trimmed and rejects invalid characters instead of stripping them. Unicode letters and combining marks, spaces, apostrophes, hyphens, and periods are allowed in names; digits, emoji, and other symbols are rejected. Suffix must be blank or one of `Jr.`, `Sr.`, `II`, `III`, `IV`, or `V`. Email is a practical ASCII address with no consecutive/leading/trailing local-part dots, case-folded to lowercase. Phone must be E.164. Location allows letters, digits, spaces, comma, period, apostrophe, hyphen, slash, and `#`. Passwords are never character-filtered.
- Changing a password requires the matching current password, a new password, and a confirmation that exactly matches the new password. Password changes are served by the dedicated password endpoint under `/api/profiles`; an Admin changing another account's password must also supply that account's current password. Email changes must remain unique among active accounts.
- Profile reads, updates, email changes, password changes, Admin account creation, and account soft-deletion are served by `/api/profiles`; see [API Endpoints](API_ENDPOINTS.md) and [Authorization](AUTHORIZATION.md). The Flutter client calls `/api/auth/register`, `/api/auth/login`, and the profile read/update endpoints; refresh tokens and the remaining client integrations are still pending.

## Related Documentation

- [Documentation index](README.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Authorization](AUTHORIZATION.md)
- [Request Pipeline](REQUEST_PIPELINE.md)
- [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md)
