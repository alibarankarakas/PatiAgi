using System.ComponentModel.DataAnnotations;

namespace PatiAgi.Models;

public enum HayvanTuru
{
    [Display(Name = "Kedi")] Kedi,
    [Display(Name = "Köpek")] Kopek,
    [Display(Name = "Kuş")] Kus,
    [Display(Name = "Diğer")] Diger
}

public enum CiddiyetDerecesi
{
    [Display(Name = "Hafif")] Hafif,
    [Display(Name = "Orta")] Orta,
    [Display(Name = "Ağır / Acil")] Agir
}

public enum BildirimDurumu
{
    [Display(Name = "Yeni")] Yeni,
    [Display(Name = "Ekip Yolda")] EkipYolda,
    [Display(Name = "Tedavi Ediliyor")] TedaviEdiliyor,
    [Display(Name = "Çözüldü")] Cozuldu
}

public class YaraliBildirimi
{
    public int Id { get; set; }

    [Display(Name = "Hayvan Türü")]
    public HayvanTuru Hayvan { get; set; }

    [Display(Name = "Durumun Ciddiyeti")]
    public CiddiyetDerecesi Ciddiyet { get; set; } = CiddiyetDerecesi.Orta;

    [Display(Name = "Açıklama")]
    [Required(ErrorMessage = "Lütfen durumu kısaca anlatınız.")]
    [StringLength(500, MinimumLength = 10, ErrorMessage = "Açıklama 10-500 karakter olmalıdır.")]
    public string Aciklama { get; set; } = "";

    [Display(Name = "İlçe")]
    [Required(ErrorMessage = "Lütfen bir ilçe seçiniz.")]
    public string Ilce { get; set; } = "";

    [Display(Name = "Konum Tarifi")]
    [Required(ErrorMessage = "Konum tarifi zorunludur.")]
    [StringLength(150)]
    public string KonumTarifi { get; set; } = "";

    [Display(Name = "Bildiren Kişi")]
    [Required(ErrorMessage = "Adınızı giriniz.")]
    [StringLength(50)]
    public string BildirenKisi { get; set; } = "";

    [Display(Name = "Telefon")]
    [Phone(ErrorMessage = "Geçerli bir telefon numarası giriniz.")]
    public string? BildirenTelefon { get; set; }

    [Display(Name = "Durum")]
    public BildirimDurumu Durum { get; set; } = BildirimDurumu.Yeni;

    public DateTime BildirimTarihi { get; set; } = DateTime.Now;

    public string CiddiyetCss => Ciddiyet switch
    {
        CiddiyetDerecesi.Hafif => "ok",
        CiddiyetDerecesi.Orta => "warn",
        _ => "danger"
    };

    public string HayvanEmoji => Hayvan switch
    {
        HayvanTuru.Kedi => "🐱",
        HayvanTuru.Kopek => "🐶",
        HayvanTuru.Kus => "🐦",
        _ => "🐾"
    };
}
