---
name: bullymap-backend-s3-storage
description: Use for the Bully Map backend when adding, changing or reviewing Amazon S3 file storage, uploads, downloads or CloudFront delivery in an ASP.NET Core Web API (C#).
---

# Bully Map backend: Amazon S3 storage (ASP.NET Core Web API)

The Bully Map app is offline-first. It must keep working without this backend, so clients cache downloaded images and queue or retry uploads.

## 1. Inspect before writing code

Read the project first: target framework, folder structure, controller vs minimal API style, DI conventions, authentication, database and ORM. Follow what is there.

Ask only for what the code cannot answer:

- File types and maximum size
- Public or private reads
- Who may upload and delete
- Hosting (AWS, VPS, other cloud, local only)

Default assumption when unanswered: images up to 5 MB, public reads, authenticated writes, local development.

## 2. Choose the flow

| Situation | Flow |
|---|---|
| Small images or documents | Client to API to S3 |
| Large files, video, heavy traffic | Presigned PUT or POST URL, client to S3 |
| Public reads | CloudFront with Origin Access Control |
| Private reads | Ownership check, then short-lived presigned GET |

## 3. Non-negotiable rules

1. Keep S3 Block Public Access on. Do not use object ACLs.
2. Never put access keys in code, `appsettings*.json` or Git. Use the SDK default credential chain: a named profile locally, an IAM role on AWS, a secrets manager or environment variables elsewhere.
3. IAM is least privilege: only the actions used, only on the app's bucket and prefix. Add `s3:GetObject` only if the API reads or presigns reads.
4. Generate object keys on the server (`{prefix}/{guid}{ext}`). Never use the client's filename as the key.
5. Verify file type from the bytes, not the extension or `Content-Type`.
6. Enforce a size limit at the request level and in code.
7. Strip metadata from public images (EXIF can hold GPS): apply the EXIF orientation, then re-encode. Check pixel dimensions before fully decoding.
8. Writes and deletes require authentication and an ownership check.
9. Store the object key in the database, not the full URL.
10. Accept and pass a `CancellationToken` through every async call.
11. Controllers depend on a storage interface, never on `IAmazonS3`.

## 4. Implementation

Packages:

```bash
dotnet add package AWSSDK.S3
dotnet add package AWSSDK.Extensions.NETCore.Setup
```

Configuration (no secrets):

```json
{
  "AWS": { "Profile": "s3-dev", "Region": "ap-southeast-1" },
  "Storage": { "Bucket": "YOUR-BUCKET", "PublicBaseUrl": "https://dxxxx.cloudfront.net" }
}
```

Keep `Profile` in `appsettings.Development.json` only.

Registration, failing fast on bad config:

```csharp
builder.Services.AddDefaultAWSOptions(builder.Configuration.GetAWSOptions());
builder.Services.AddAWSService<IAmazonS3>();
builder.Services.AddOptions<StorageOptions>()
    .Bind(builder.Configuration.GetSection("Storage"))
    .Validate(o => !string.IsNullOrWhiteSpace(o.Bucket), "Storage:Bucket is required")
    .Validate(o => Uri.IsWellFormedUriString(o.PublicBaseUrl, UriKind.Absolute),
        "Storage:PublicBaseUrl must be an absolute URL")
    .ValidateOnStart();
builder.Services.AddScoped<IImageStorage, S3ImageStorage>();
```

Storage service:

```csharp
public class StorageOptions
{
    public string Bucket { get; set; } = "";
    public string PublicBaseUrl { get; set; } = "";
}

public interface IImageStorage
{
    Task<string> UploadAsync(Stream content, string extension, string contentType, CancellationToken ct);
    Task DeleteAsync(string key, CancellationToken ct);
    string GetUrl(string key);
}

public class S3ImageStorage(IAmazonS3 s3, IOptions<StorageOptions> options) : IImageStorage
{
    private readonly StorageOptions _options = options.Value;

    public async Task<string> UploadAsync(Stream content, string extension, string contentType, CancellationToken ct)
    {
        var key = $"images/{Guid.NewGuid():N}{extension}";
        var request = new PutObjectRequest
        {
            BucketName = _options.Bucket,
            Key = key,
            InputStream = content,
            ContentType = contentType
        };
        request.Headers.CacheControl = "public, max-age=31536000, immutable";
        await s3.PutObjectAsync(request, ct);
        return key;
    }

    public Task DeleteAsync(string key, CancellationToken ct) =>
        s3.DeleteObjectAsync(_options.Bucket, key, ct);

    public string GetUrl(string key) => $"{_options.PublicBaseUrl.TrimEnd('/')}/{key}";
}
```

The upload endpoint must, in order: authorize, check size, detect type from magic bytes (JPEG, PNG, WebP), sanitize (rule 7), upload, save the metadata row, return key and URL.

## 5. Consistency between S3 and the database

- Upload, then insert the row. If the insert fails, delete the object.
- On delete: check ownership, mark or remove the row, then delete the object. Retry failed object deletes in a background job.
- Suggested columns: `Id`, `OwnerId`, `ObjectKey` (unique), `ContentType`, `SizeBytes`, `CreatedAt`.
- A deleted public file can stay in the CloudFront cache. Invalidate it if removal must be immediate.

## 6. Presigned uploads (large files)

- The server chooses the key and keeps the expiry short (about 5 minutes).
- A presigned PUT does not by itself cap file size. Use a presigned POST with a `content-length-range` condition, or sign the exact content length.
- Upload to a `pending/` prefix. Confirm with the API, verify size and type, then promote. Expire `pending/` with a lifecycle rule.
- Browser clients need a bucket CORS rule limited to known origins.

## 7. Verify before reporting done

- [ ] Build succeeds with no new warnings
- [ ] Tests use a fake `IImageStorage`: valid upload, oversized file, wrong type, unauthenticated, deleting another user's file
- [ ] A rotated phone photo keeps its orientation and has no GPS metadata after upload
- [ ] One real upload, read through CloudFront, and delete against a dev bucket
- [ ] Direct S3 object URL returns AccessDenied
- [ ] No secrets in the diff
- [ ] Rate limiting and upload quota handled or reported as open

Report anything not verified as not verified.