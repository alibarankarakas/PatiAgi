using System.ComponentModel.DataAnnotations;
using System.Reflection;

namespace PatiAgi.Helpers;

public static class GorunumYardimcisi
{
    public static string GorunenAd(this Enum deger)
    {
        var uye = deger.GetType().GetMember(deger.ToString()).FirstOrDefault();
        return uye?.GetCustomAttribute<DisplayAttribute>()?.GetName() ?? deger.ToString();
    }

    public static string GecenSure(DateTime? tarih)
    {
        if (tarih is null) return "Hiç doldurulmadı";
        var fark = DateTime.Now - tarih.Value;
        if (fark.TotalMinutes < 1) return "az önce";
        if (fark.TotalMinutes < 60) return $"{(int)fark.TotalMinutes} dakika önce";
        if (fark.TotalHours < 24) return $"{(int)fark.TotalHours} saat önce";
        return $"{(int)fark.TotalDays} gün önce";
    }
}
