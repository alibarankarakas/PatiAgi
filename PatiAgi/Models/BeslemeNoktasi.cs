using System.ComponentModel.DataAnnotations;

namespace PatiAgi.Models;

public enum NoktaTuru
{
    [Display(Name = "Mama")] Mama,
    [Display(Name = "Su")] Su,
    [Display(Name = "Mama + Su")] MamaVeSu
}

public enum NoktaDurumu
{
    [Display(Name = "Dolu")] Dolu,
    [Display(Name = "Azalıyor")] Azaliyor,
    [Display(Name = "Acil")] Acil
}

public class BeslemeNoktasi
{
    public const int UyariSaati = 12;
    public const int KritikSaat = 24;

    public int Id { get; set; }

    [Display(Name = "Nokta Adı")]
    [Required(ErrorMessage = "Nokta adı zorunludur.")]
    [StringLength(60, MinimumLength = 3, ErrorMessage = "Nokta adı 3-60 karakter olmalıdır.")]
    public string Ad { get; set; } = "";

    [Display(Name = "İlçe")]
    [Required(ErrorMessage = "Lütfen bir ilçe seçiniz.")]
    public string Ilce { get; set; } = "";

    [Display(Name = "Adres / Tarif")]
    [Required(ErrorMessage = "Adres veya yer tarifi zorunludur.")]
    [StringLength(150, ErrorMessage = "En fazla 150 karakter girebilirsiniz.")]
    public string Adres { get; set; } = "";

    [Display(Name = "Nokta Türü")]
    public NoktaTuru Tur { get; set; } = NoktaTuru.MamaVeSu;

    [Display(Name = "Notlar")]
    [StringLength(300, ErrorMessage = "En fazla 300 karakter girebilirsiniz.")]
    public string? Notlar { get; set; }

    [Display(Name = "Ekleyen Gönüllü")]
    [Required(ErrorMessage = "Adınızı giriniz.")]
    [StringLength(50)]
    public string EkleyenGonullu { get; set; } = "";

    [Display(Name = "Kabı şu an doldurdum")]
    public bool SimdiDolduruldu { get; set; }

    [Display(Name = "Fotoğraf (isteğe bağlı)")]
    public IFormFile? Fotograf { get; set; }

    public bool FotografVar { get; set; }

    public DateTime EklenmeTarihi { get; set; } = DateTime.Now;
    public DateTime? SonDoldurmaTarihi { get; set; }

    public double DoldurmadanBeriGecenSaat =>
        SonDoldurmaTarihi is null ? double.MaxValue : (DateTime.Now - SonDoldurmaTarihi.Value).TotalHours;

    public NoktaDurumu Durum => DoldurmadanBeriGecenSaat switch
    {
        < UyariSaati => NoktaDurumu.Dolu,
        < KritikSaat => NoktaDurumu.Azaliyor,
        _ => NoktaDurumu.Acil
    };

    public string DurumCss => Durum switch
    {
        NoktaDurumu.Dolu => "ok",
        NoktaDurumu.Azaliyor => "warn",
        _ => "danger"
    };
}
