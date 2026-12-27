namespace backend.Services.ImageStorage
{
  public enum ImageProcessingFailure
  {
    None,
    Empty,
    TooLarge,
    UnsupportedType,
    InvalidImage,
    DimensionsExceeded
  }
}
