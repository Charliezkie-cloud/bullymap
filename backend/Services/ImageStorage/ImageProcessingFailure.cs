namespace backend.Services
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
