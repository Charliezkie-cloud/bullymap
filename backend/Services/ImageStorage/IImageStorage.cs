namespace backend.Services.ImageStorage
{
  public interface IImageStorage
  {
    Task<string> UploadAsync(
      Stream content,
      string extension,
      string contentType,
      CancellationToken cancellationToken);

    Task<string> CopyAsync(
      string sourceKey,
      CancellationToken cancellationToken);

    Task DeleteAsync(
      string key,
      CancellationToken cancellationToken);

    string GetUrl(string key);
  }
}
