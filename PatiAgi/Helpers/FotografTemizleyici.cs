using System.Buffers.Binary;
using System.Text;

namespace PatiAgi.Helpers;

public static class FotografTemizleyici
{
    public const int EnBuyukBoyut = 5 * 1024 * 1024;

    private static readonly byte[] PngImzasi = { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A };
    private static readonly HashSet<string> PngParcalari = new()
        { "IHDR", "PLTE", "IDAT", "IEND", "tRNS", "gAMA", "cHRM", "sRGB", "iCCP", "sBIT", "pHYs" };

    public static (string Tur, byte[] Icerik)? Temizle(byte[] dosya)
    {
        try
        {
            if (dosya.AsSpan().StartsWith(PngImzasi)) return ("image/png", PngTemizle(dosya));
            if (dosya.AsSpan().StartsWith(new byte[] { 0xFF, 0xD8, 0xFF })) return ("image/jpeg", JpegTemizle(dosya));
        }
        catch (Exception hata) when (hata is ArgumentException or IndexOutOfRangeException or InvalidDataException)
        {
        }
        return null;
    }

    private static byte[] JpegTemizle(byte[] d)
    {
        using var cikti = new MemoryStream(d.Length);
        cikti.Write(d, 0, 2);
        var i = 2;
        while (true)
        {
            if (d[i] != 0xFF) throw new InvalidDataException();
            while (d[i + 1] == 0xFF) i++;
            var isaret = d[i + 1];

            if (isaret == 0xD9)
            {
                cikti.Write(d, i, 2);
                return cikti.ToArray();
            }

            var son = i + 2 + BinaryPrimitives.ReadUInt16BigEndian(d.AsSpan(i + 2, 2));
            var bolum = d.AsSpan(i, son - i);
            if (JpegBolumuKalsin(isaret, bolum)) cikti.Write(bolum);
            i = son;

            if (isaret != 0xDA) continue;
            var bas = i;
            while (d[i] != 0xFF || d[i + 1] is 0x00 or 0xFF or (>= 0xD0 and <= 0xD7)) i++;
            cikti.Write(d, bas, i - bas);
        }
    }

    private static bool JpegBolumuKalsin(byte isaret, ReadOnlySpan<byte> bolum) => isaret switch
    {
        0xE0 or 0xEE => true,
        0xE2 => bolum[4..].StartsWith("ICC_PROFILE"u8),
        >= 0xE1 and <= 0xEF or 0xFE => false,
        _ => true
    };

    private static byte[] PngTemizle(byte[] d)
    {
        using var cikti = new MemoryStream(d.Length);
        cikti.Write(PngImzasi);
        var i = PngImzasi.Length;
        while (true)
        {
            var boy = checked((int)Math.Min(BinaryPrimitives.ReadUInt32BigEndian(d.AsSpan(i, 4)), (uint)d.Length)) + 12;
            var parca = d.AsSpan(i, boy);
            var ad = Encoding.ASCII.GetString(parca.Slice(4, 4));
            if (PngParcalari.Contains(ad)) cikti.Write(parca);
            if (ad == "IEND") return cikti.ToArray();
            i += boy;
        }
    }
}
