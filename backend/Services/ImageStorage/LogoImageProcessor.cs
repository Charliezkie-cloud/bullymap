using SkiaSharp;

namespace backend.Services.ImageStorage
{
  public class LogoImageProcessor
  {
    private const int ReadBufferSize = 81920;
    private const int LossyQuality = 85;

    private static readonly SKSamplingOptions SamplingOptions = new(
      SKFilterMode.Nearest,
      SKMipmapMode.None);

    public async Task<ImageProcessingResult> ProcessAsync(
      Stream content,
      CancellationToken cancellationToken)
    {
      var bytes = await ReadContentAsync(content, cancellationToken);
      if (bytes is null)
      {
        return TooLarge();
      }

      if (bytes.Length == 0)
      {
        return ImageProcessingResult.Invalid(
          ImageProcessingFailure.Empty,
          "Logo image is empty.");
      }

      var imageKind = DetectFormat(bytes);
      if (imageKind is null)
      {
        return Unsupported();
      }

      try
      {
        using var contentStream = new MemoryStream(bytes, writable: false);
        using var codec = SKCodec.Create(contentStream);
        if (codec is null || codec.EncodedFormat != imageKind.Format)
        {
          return InvalidImage();
        }

        var info = codec.Info;
        if (info.Width <= 0 || info.Height <= 0)
        {
          return InvalidImage();
        }

        if (info.Width > ImageUploadLimits.MaxDimension ||
          info.Height > ImageUploadLimits.MaxDimension ||
          (long)info.Width * info.Height > ImageUploadLimits.MaxPixels)
        {
          return ImageProcessingResult.Invalid(
            ImageProcessingFailure.DimensionsExceeded,
            "Logo image must be at most 4096 pixels per side and 16 megapixels.");
        }

        using var source = SKBitmap.Decode(codec);
        if (source is null)
        {
          return InvalidImage();
        }

        using var oriented = ApplyOrientation(source, codec.EncodedOrigin);
        using var image = SKImage.FromBitmap(oriented);

        var qualities = imageKind.Format is SKEncodedImageFormat.Jpeg or SKEncodedImageFormat.Webp
          ? new[] { LossyQuality, 75, 65, 55 }
          : new[] { 100 };

        foreach (var quality in qualities)
        {
          using var data = image.Encode(imageKind.Format, quality);
          if (data is null)
          {
            return InvalidImage();
          }

          if (data.Size <= ImageUploadLimits.MaxFileBytes)
          {
            return ImageProcessingResult.Success(
              data.ToArray(),
              imageKind.Extension,
              imageKind.ContentType);
          }
        }

        return TooLarge();
      }
      catch (Exception exception) when (exception is not OperationCanceledException)
      {
        return InvalidImage();
      }
    }

    private static async Task<byte[]?> ReadContentAsync(
      Stream content,
      CancellationToken cancellationToken)
    {
      using var buffer = new MemoryStream();
      var chunk = new byte[ReadBufferSize];

      while (true)
      {
        var read = await content.ReadAsync(
          chunk.AsMemory(0, chunk.Length),
          cancellationToken);
        if (read == 0)
        {
          return buffer.ToArray();
        }

        if (buffer.Length + read > ImageUploadLimits.MaxFileBytes)
        {
          return null;
        }

        buffer.Write(chunk, 0, read);
      }
    }

    private static ImageFormat? DetectFormat(ReadOnlySpan<byte> content)
    {
      if (content.Length >= 3 &&
        content[0] == 0xFF &&
        content[1] == 0xD8 &&
        content[2] == 0xFF)
      {
        return new ImageFormat(
          SKEncodedImageFormat.Jpeg,
          ".jpg",
          "image/jpeg");
      }

      ReadOnlySpan<byte> pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      if (content.StartsWith(pngSignature))
      {
        return new ImageFormat(
          SKEncodedImageFormat.Png,
          ".png",
          "image/png");
      }

      if (content.Length >= 12 &&
        content[..4].SequenceEqual("RIFF"u8) &&
        content[8..12].SequenceEqual("WEBP"u8))
      {
        return new ImageFormat(
          SKEncodedImageFormat.Webp,
          ".webp",
          "image/webp");
      }

      return null;
    }

    private static SKBitmap ApplyOrientation(SKBitmap source, SKEncodedOrigin origin)
    {
      var swapsDimensions = origin is
        SKEncodedOrigin.LeftTop or
        SKEncodedOrigin.RightTop or
        SKEncodedOrigin.RightBottom or
        SKEncodedOrigin.LeftBottom;

      var width = swapsDimensions ? source.Height : source.Width;
      var height = swapsDimensions ? source.Width : source.Height;
      var result = new SKBitmap(new SKImageInfo(
        width,
        height,
        SKColorType.Rgba8888,
        SKAlphaType.Premul));

      using var canvas = new SKCanvas(result);
      canvas.Clear(SKColors.Transparent);
      canvas.SetMatrix(CreateOrientationMatrix(origin, source.Width, source.Height));
      using var image = SKImage.FromBitmap(source);
      canvas.DrawImage(image, 0, 0, SamplingOptions, null);
      canvas.Flush();

      return result;
    }

    private static SKMatrix CreateOrientationMatrix(
      SKEncodedOrigin origin,
      int width,
      int height)
    {
      return origin switch
      {
        SKEncodedOrigin.TopLeft => SKMatrix.Identity,
        SKEncodedOrigin.TopRight => new SKMatrix(
          -1, 0, width,
          0, 1, 0,
          0, 0, 1),
        SKEncodedOrigin.BottomRight => new SKMatrix(
          -1, 0, width,
          0, -1, height,
          0, 0, 1),
        SKEncodedOrigin.BottomLeft => new SKMatrix(
          1, 0, 0,
          0, -1, height,
          0, 0, 1),
        SKEncodedOrigin.LeftTop => new SKMatrix(
          0, 1, 0,
          1, 0, 0,
          0, 0, 1),
        SKEncodedOrigin.RightTop => new SKMatrix(
          0, -1, height,
          1, 0, 0,
          0, 0, 1),
        SKEncodedOrigin.RightBottom => new SKMatrix(
          0, -1, height,
          -1, 0, width,
          0, 0, 1),
        SKEncodedOrigin.LeftBottom => new SKMatrix(
          0, 1, 0,
          -1, 0, width,
          0, 0, 1),
        _ => SKMatrix.Identity
      };
    }

    private static ImageProcessingResult TooLarge()
    {
      return ImageProcessingResult.Invalid(
        ImageProcessingFailure.TooLarge,
        "Logo image must be at most 5 MB.");
    }

    private static ImageProcessingResult Unsupported()
    {
      return ImageProcessingResult.Invalid(
        ImageProcessingFailure.UnsupportedType,
        "Logo must be a JPEG, PNG, or WebP image.");
    }

    private static ImageProcessingResult InvalidImage()
    {
      return ImageProcessingResult.Invalid(
        ImageProcessingFailure.InvalidImage,
        "Logo image is not valid.");
    }

    private sealed record ImageFormat(
      SKEncodedImageFormat Format,
      string Extension,
      string ContentType);
  }
}
