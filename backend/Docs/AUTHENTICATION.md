# Authentication

Authentication is implemented by `AuthService` and uses password credentials with HS256 JWTs. Authorization roles and ownership checks are documented separately in [Authorization](AUTHORIZATION.md).

## Implementation Rules

- `AuthService` owns validation, password hashing, user/profile creation, login verification, and token issuance. The controller only maps results to HTTP.
- Registration creates one `User` and one `Profile` in a single `SaveChangesAsync` call. It always assigns `Member`; roles never come from the request.
- Passwords are hashed with the framework `PasswordHasher<User>`. Login accepts the same password without trimming and rehashes when requested.
- Tokens are HS256 JWTs with the public UUIDv7 as `sub`, plus `email`, `role`, and `jti`. They expire after the configured lifetime; there are no refresh tokens, revocation, email verification, or password recovery.
- Access tokens are returned only in the response body. Signing keys and passwords must never be logged, committed, or returned.
- The signing key is read from `Jwt:SigningKey` through environment configuration/user secrets and must be at least 32 bytes. Issuer, audience, and access-token minutes are non-secret settings in `appsettings.json`. Startup fails when required JWT settings are invalid.
- Auth endpoints have a fixed-window limit of 10 requests per minute per connection IP.
- Registration trims strings and rejects invalid characters instead of stripping them. Unicode letters and combining marks, spaces, apostrophes, hyphens, and periods are allowed in names; digits, emoji, and other symbols are rejected. Suffix must be blank or one of `Jr.`, `Sr.`, `II`, `III`, `IV`, or `V`. Email is a practical ASCII address with no consecutive/leading/trailing local-part dots. Phone must be E.164. Location allows letters, digits, spaces, comma, period, apostrophe, hyphen, slash, and `#`. Passwords are never character-filtered.
- There is no server profile-update endpoint; the Flutter profile screen remains local.

## Related Documentation

- [Documentation index](README.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Authorization](AUTHORIZATION.md)
- [Request Pipeline](REQUEST_PIPELINE.md)
- [Validation, Errors, Security, and Configuration](VALIDATION_ERRORS_SECURITY_AND_CONFIGURATION.md)
