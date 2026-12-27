namespace backend.Services.ImageStorage
{
  public class ImageProcessingResult
  {
    private ImageProcessingResult(
      ImageProcessingFailure failure,
      byte[]? content,
      string? extension,
      string? contentType,
      string? error)
    {
      Failure = failure;
      Content = content;
      Extension = extension;
      ContentType = contentType;
      Error = error;
    }

    public ImageProcessingFailure Failure { get; }
    public byte[]? Content { get; }
    public string? Extension { get; }
    public string? ContentType { get; }
    public string? Error { get; }
    public bool IsSuccess => Failure == ImageProcessingFailure.None;

    public static ImageProcessingResult Success(
      byte[] content,
      string extension,
      string contentType)
    {
      return new ImageProcessingResult(
        ImageProcessingFailure.None,
        content,
        extension,
        contentType,
        null);
    }

    public static ImageProcessingResult Invalid(
      ImageProcessingFailure failure,
      string error)
    {
      return new ImageProcessingResult(failure, null, null, null, error);
    }
  }
}
