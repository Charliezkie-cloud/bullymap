using System.Buffers.Binary;
using SkiaSharp;

namespace backend.Tests.Infrastructure
{
  public static class TestImages
  {
    public static byte[] CreateJpeg(
      int width,
      int height,
      Action<SKCanvas> draw)
    {
      return CreateImage(SKEncodedImageFormat.Jpeg, width, height, 100, draw);
    }

    public static byte[] CreatePng(
      int width,
      int height,
      Action<SKCanvas> draw)
    {
      return CreateImage(SKEncodedImageFormat.Png, width, height, 100, draw);
    }

    public static byte[] CreateWebp(
      int width,
      int height,
      Action<SKCanvas> draw)
    {
      return CreateImage(SKEncodedImageFormat.Webp, width, height, 100, draw);
    }

    public static byte[] CreateTwoToneJpeg()
    {
      return CreateJpeg(8, 4, canvas =>
      {
        canvas.Clear(SKColors.Blue);
        canvas.DrawRect(0, 0, 4, 4, new SKPaint { Color = SKColors.Red });
      });
    }

    public static byte[] AddExifOrientationAndGps(
      byte[] jpeg,
      ushort orientation)
    {
      var tiff = new byte[56];
      tiff[0] = 0x49;
      tiff[1] = 0x49;
      tiff[2] = 0x2A;
      tiff[3] = 0x00;
      BinaryPrimitives.WriteUInt32LittleEndian(tiff.AsSpan(4), 8);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(8), 2);

      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(10), 0x0112);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(12), 3);
      BinaryPrimitives.WriteUInt32LittleEndian(tiff.AsSpan(14), 1);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(18), orientation);

      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(22), 0x8825);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(24), 4);
      BinaryPrimitives.WriteUInt32LittleEndian(tiff.AsSpan(26), 1);
      BinaryPrimitives.WriteUInt32LittleEndian(tiff.AsSpan(30), 38);

      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(38), 1);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(40), 0x0001);
      BinaryPrimitives.WriteUInt16LittleEndian(tiff.AsSpan(42), 2);
      BinaryPrimitives.WriteUInt32LittleEndian(tiff.AsSpan(44), 2);
      tiff[48] = (byte)'N';

      var payload = new byte[6 + tiff.Length];
      "Exif\0\0"u8.CopyTo(payload);
      tiff.AsSpan().CopyTo(payload.AsSpan(6));

      var segment = new byte[4 + payload.Length];
      segment[0] = 0xFF;
      segment[1] = 0xE1;
      BinaryPrimitives.WriteUInt16BigEndian(segment.AsSpan(2), (ushort)(2 + payload.Length));
      payload.AsSpan().CopyTo(segment.AsSpan(4));

      var result = new byte[jpeg.Length + segment.Length];
      jpeg.AsSpan(0, 2).CopyTo(result);
      segment.AsSpan().CopyTo(result.AsSpan(2));
      jpeg.AsSpan(2).CopyTo(result.AsSpan(2 + segment.Length));
      return result;
    }

    public static bool ContainsExifMarker(byte[] image)
    {
      return image.AsSpan().IndexOf("Exif\0\0"u8) >= 0;
    }

    private static byte[] CreateImage(
      SKEncodedImageFormat format,
      int width,
      int height,
      int quality,
      Action<SKCanvas> draw)
    {
      using var bitmap = new SKBitmap(new SKImageInfo(
        width,
        height,
        SKColorType.Rgba8888,
        SKAlphaType.Premul));
      using (var canvas = new SKCanvas(bitmap))
      {
        canvas.Clear(SKColors.Transparent);
        draw(canvas);
        canvas.Flush();
      }

      using var image = SKImage.FromBitmap(bitmap);
      using var data = image.Encode(format, quality);
      return data.ToArray();
    }
  }
}
