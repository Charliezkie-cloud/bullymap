namespace backend.Services.ImageStorage
{
  public class StorageOptions
  {
    public const string SectionName = "Storage";

    public string Bucket { get; set; } = string.Empty;
    public string PublicBaseUrl { get; set; } = string.Empty;
  }
}
