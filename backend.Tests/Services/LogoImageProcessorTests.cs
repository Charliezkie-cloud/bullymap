using backend.Services.ImageStorage;
using backend.Tests.Infrastructure;
using SkiaSharp;
using Xunit;

namespace backend.Tests.Services
{
  public class LogoImageProcessorTests
  {
    private readonly LogoImageProcessor _processor = new();

    [Fact]
    public async Task ProcessAsync_AcceptsJpegPngAndWebp()
    {
      var cases = new[]
      {
        (Content: TestImages.CreateJpeg(4, 4, canvas => canvas.Clear(SKColors.Red)), Extension: ".jpg", ContentType: "image/jpeg"),
        (Content: TestImages.CreatePng(4, 4, canvas => canvas.Clear(SKColors.Green)), Extension: ".png", ContentType: "image/png"),
        (Content: TestImages.CreateWebp(4, 4, canvas => canvas.Clear(SKColors.Blue)), Extension: ".webp", ContentType: "image/webp")
      };

      foreach (var testCase in cases)
      {
        using var content = new MemoryStream(testCase.Content);
        var result = await _processor.ProcessAsync(content, CancellationToken.None);

        Assert.Equal(ImageProcessingFailure.None, result.Failure);
        Assert.Equal(testCase.Extension, result.Extension);
        Assert.Equal(testCase.ContentType, result.ContentType);
        Assert.NotNull(result.Content);
        Assert.NotEmpty(result.Content);
        Assert.True(result.Content.Length <= ImageUploadLimits.MaxFileBytes);
      }
    }

    [Fact]
    public async Task ProcessAsync_AppliesExifOrientationAndRemovesExifMetadata()
    {
      var content = TestImages.AddExifOrientationAndGps(
        TestImages.CreateTwoToneJpeg(),
        orientation: 6);
      using var inputCodec = SKCodec.Create(new MemoryStream(content));
      Assert.NotNull(inputCodec);
      Assert.Equal(SKEncodedOrigin.RightTop, inputCodec.EncodedOrigin);

      using var stream = new MemoryStream(content);
      var result = await _processor.ProcessAsync(stream, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.None, result.Failure);
      Assert.NotNull(result.Content);
      Assert.False(TestImages.ContainsExifMarker(result.Content!));

      using var output = SKBitmap.Decode(result.Content);
      Assert.NotNull(output);
      Assert.Equal(4, output.Width);
      Assert.Equal(8, output.Height);
      Assert.True(output.GetPixel(1, 1).Red > output.GetPixel(1, 1).Blue);
      Assert.True(output.GetPixel(1, 6).Blue > output.GetPixel(1, 6).Red);
    }

    [Fact]
    public async Task ProcessAsync_RejectsEmptyContent()
    {
      using var content = new MemoryStream();

      var result = await _processor.ProcessAsync(content, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.Empty, result.Failure);
    }

    [Fact]
    public async Task ProcessAsync_RejectsFilesOverFiveMegabytes()
    {
      var content = new byte[ImageUploadLimits.MaxFileBytes + 1];
      content[0] = 0xFF;
      content[1] = 0xD8;
      content[2] = 0xFF;

      using var stream = new MemoryStream(content);
      var result = await _processor.ProcessAsync(stream, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.TooLarge, result.Failure);
    }

    [Fact]
    public async Task ProcessAsync_RejectsUnsupportedFileSignatures()
    {
      using var stream = new MemoryStream("GIF89a"u8.ToArray());

      var result = await _processor.ProcessAsync(stream, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.UnsupportedType, result.Failure);
    }

    [Fact]
    public async Task ProcessAsync_RejectsMalformedJpeg()
    {
      var content = new byte[] { 0xFF, 0xD8, 0xFF, 0x00, 0x01, 0x02 };
      using var stream = new MemoryStream(content);

      var result = await _processor.ProcessAsync(stream, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.InvalidImage, result.Failure);
    }

    [Fact]
    public async Task ProcessAsync_RejectsImagesOverTheDimensionLimit()
    {
      var content = TestImages.CreatePng(4097, 1, canvas => canvas.Clear(SKColors.White));
      using var stream = new MemoryStream(content);

      var result = await _processor.ProcessAsync(stream, CancellationToken.None);

      Assert.Equal(ImageProcessingFailure.DimensionsExceeded, result.Failure);
    }
  }
}
