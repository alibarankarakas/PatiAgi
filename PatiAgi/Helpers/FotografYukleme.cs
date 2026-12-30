using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace PatiAgi.Helpers;

public static class FotografYukleme
{
    public static (string Tur, byte[] Icerik)? FotografiOku(this ModelStateDictionary durum, string alan, IFormFile? dosya)
    {
        if (dosya is null) return null;
        if (dosya.Length > FotografTemizleyici.EnBuyukBoyut)
        {
            durum.AddModelError(alan, "Fotoğraf en fazla 5 MB olabilir.");
            return null;
        }

        using var bellek = new MemoryStream();
        dosya.CopyTo(bellek);
        var sonuc = FotografTemizleyici.Temizle(bellek.ToArray());
        if (sonuc is null)
            durum.AddModelError(alan, "Yalnızca JPG veya PNG fotoğraf yükleyebilirsin.");
        return sonuc;
    }
}
