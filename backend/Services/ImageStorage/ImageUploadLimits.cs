namespace backend.Services.ImageStorage
{
  public static class ImageUploadLimits
  {
    public const string FilePartName = "file";
    public const long MaxFileBytes = 5 * 1024 * 1024;
    public const long MaxRequestBytes = MaxFileBytes + (256 * 1024);
    public const int MaxDimension = 4096;
    public const long MaxPixels = 16_000_000;
  }
}
