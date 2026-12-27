using backend.Services.ImageStorage;

namespace backend.Tests.Infrastructure
{
  public sealed class FakeImageStorage : IImageStorage
  {
    private int _nextKey;

    public List<UploadedImage> Uploads { get; } = [];
    public List<CopiedImage> Copies { get; } = [];
    public List<string> DeletedKeys { get; } = [];
    public bool FailUploads { get; set; }
    public bool FailCopies { get; set; }
    public bool FailDeletes { get; set; }

    public async Task<string> UploadAsync(
      Stream content,
      string extension,
      string contentType,
      CancellationToken cancellationToken)
    {
      if (FailUploads)
      {
        throw new ImageStorageException("Simulated upload failure.");
      }

      using var buffer = new MemoryStream();
      await content.CopyToAsync(buffer, cancellationToken);
      var key = NextKey(extension);
      Uploads.Add(new UploadedImage(key, extension, contentType, buffer.ToArray()));
      return key;
    }

    public Task<string> CopyAsync(
      string sourceKey,
      CancellationToken cancellationToken)
    {
      if (FailCopies)
      {
        throw new ImageStorageException("Simulated copy failure.");
      }

      var destinationKey = NextKey(Path.GetExtension(sourceKey));
      Copies.Add(new CopiedImage(sourceKey, destinationKey));
      return Task.FromResult(destinationKey);
    }

    public Task DeleteAsync(
      string key,
      CancellationToken cancellationToken)
    {
      if (FailDeletes)
      {
        throw new ImageStorageException("Simulated delete failure.");
      }

      DeletedKeys.Add(key);
      return Task.CompletedTask;
    }

    public string GetUrl(string key)
    {
      return $"https://cdn.example.test/{key}";
    }

    private string NextKey(string extension)
    {
      var number = Interlocked.Increment(ref _nextKey);
      return $"test-{number}{extension}";
    }
  }
}
