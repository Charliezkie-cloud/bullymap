# Image Storage

Place and place-submission logos are uploaded image files backed by Amazon S3 and delivered through CloudFront. The database stores only the object key; API responses resolve it to a CloudFront URL.

## Current Behavior

- `Places.LogoKey` and `PlaceSubmissions.LogoKey` hold server-generated keys such as `{guid}.{ext}`. They are not URLs and are not serialized in API JSON.
- Place and submission responses include a nullable `logoUrl`. It is resolved from `Storage:PublicBaseUrl` and the stored key. A missing logo returns `null`.
- The existing JSON create and update routes remain supported. To upload a logo, use a multipart variant of the same route with the existing field names plus at most one file part named `file`. JSON requests and multipart requests without a file preserve an existing logo.
- The separate logo mutations are `DELETE /api/places/{publicId}/logo` and `DELETE /api/place-submissions/{publicId}/logo`. A logo can be replaced by submitting an update with a new file; it cannot be removed through a JSON or multipart update.
- Place logos are Admin-managed. Submission logos follow the existing submission update rules: a Member may change only their own pending submission, while an Admin may change any submission. Changing an approved submission's logo does not alter the published place.
- Approval copies a submitted logo to a new place-owned key. A new listing gets the submitted logo, or no logo when none was uploaded. An edit gets the submitted logo when one is present; without one, the current place logo is preserved. The submission keeps its own object.
- Soft-deleting a place retains its logo so the place can be restored. Physically deleting a submission removes its own unreferenced object.
- An object is deleted only when no `Places` or `PlaceSubmissions` row still references its key. This protects legacy shared keys and supports the copy-on-approval flow.

## Image Rules

- Accepted input formats are JPEG, PNG, and WebP. SVG, GIF, HEIC, and other formats are rejected.
- The format is detected from the file bytes and checked against the decoded format. The original filename and declared part content type are not trusted.
- A file may be at most 5 MiB (5,242,880 bytes). The multipart request limit additionally allows 256 KiB for form overhead.
- Images may be at most 4096 pixels per side and 16 megapixels. These limits are checked before the full image is decoded.
- SkiaSharp decodes the image, applies every EXIF orientation, discards EXIF/XMP/GPS and other metadata, preserves transparency, and re-encodes the same format. JPEG and WebP are encoded at quality 85, with lower-quality retries before a result is rejected for size. PNG output is limited to 5 MiB.
- The original upload is never stored. A successful upload stores the sanitized bytes with the verified content type.

## S3 and CloudFront

- S3 Block Public Access stays on. Objects are private and have no object ACLs. CloudFront reads through an Origin Access Control and the distribution's domain is configured as `Storage:PublicBaseUrl`.
- Uploads use server-generated keys at the bucket root, with no folder prefix. Objects are written with an immutable cache header. Browser clients do not upload directly to S3, so no bucket CORS rule is needed.
- The API needs `s3:PutObject`, `s3:DeleteObject`, and `s3:GetObject` on `arn:aws:s3:::YOUR_BUCKET/*`. `s3:GetObject` is needed for the server-side copy used during approval. Grant CloudFront `s3:GetObject` through its OAC bucket policy instead of using the API role for public reads.
- The API uses the SDK default credential chain. CloudFront reads through its OAC service principal, not application credentials. Never put access keys in `appsettings` or source control. A named profile is only appropriate for local development.

Required configuration:

```json
{
  "AWS": {
    "Region": "ap-southeast-1"
  },
  "Storage": {
    "Bucket": "YOUR_BUCKET",
    "PublicBaseUrl": "https://YOUR_DISTRIBUTION.cloudfront.net"
  }
}
```

- `AWS:Region`, `Storage:Bucket`, and `Storage:PublicBaseUrl` are required. The application validates the storage settings at startup.
- `AWS:Profile` may be supplied locally through user secrets or environment variables. Production should use an IAM role or another default-chain source.
- For local development, use environment variables such as `AWS__Region`, `AWS__Profile`, `Storage__Bucket`, and `Storage__PublicBaseUrl`.

## Lifecycle and Failure Handling

- An upload or copy happens before the related database change. If the save fails, is canceled, or conflicts, the newly created object is deleted on a best-effort basis. S3 failures return `503` without changing the database.
- Replaced or removed logos are cleaned up only after a successful database commit. Cleanup failures are logged and leave an object orphaned. There is no durable outbox, background retry job, upload rate limit, malware scanner, media-assets table, or storage quota in this implementation.
- CloudFront can continue serving a removed image from cache for its cache lifetime. No invalidation is issued, and offline clients may keep their own cached copies.
- Every logo object, including a pending submission logo, is publicly readable through CloudFront if its URL is known. The GUID in the key makes URLs hard to guess, but it is not an authorization boundary. Do not put private or sensitive images in logo fields.

## Verification

Automated tests use a fake `IImageStorage` and an in-memory database. They cover image validation, EXIF rotation and metadata stripping, JSON compatibility, multipart create/update, approval copying, cleanup, authorization, and ownership checks. They do not call AWS.

Before relying on a live bucket, verify with a development environment that an upload is readable through CloudFront, deletion removes it, and a direct S3 object URL is denied.

## Related Documentation

- [Documentation index](README.md)
- [API Endpoints](API_ENDPOINTS.md)
- [Authorization](AUTHORIZATION.md)
- [Database Design](DATABASE_DESIGN.md)
- [Testing](TESTING.md)
- [Backend README](../README.md)
