namespace backend.Tests.Infrastructure
{
  public sealed record UploadedImage(
    string Key,
    string Extension,
    string ContentType,
    byte[] Content);
}
