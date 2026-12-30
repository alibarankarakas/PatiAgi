using System.ComponentModel.DataAnnotations;

namespace PatiAgi.Models;

public class BeslemeKaydi
{
    public int Id { get; set; }

    [Display(Name = "Besleme Noktası")]
    [Range(1, int.MaxValue, ErrorMessage = "Lütfen bir besleme noktası seçiniz.")]
    public int BeslemeNoktasiId { get; set; }

    [Display(Name = "Adın")]
    [Required(ErrorMessage = "Adınızı giriniz.")]
    [StringLength(50, ErrorMessage = "En fazla 50 karakter.")]
    public string GonulluAdi { get; set; } = "";

    [Display(Name = "Mama koydum")]
    public bool MamaKonuldu { get; set; } = true;

    [Display(Name = "Su koydum")]
    public bool SuKonuldu { get; set; } = true;

    [Display(Name = "Not (kaç hayvan vardı, kap durumu vb.)")]
    [StringLength(200, ErrorMessage = "En fazla 200 karakter.")]
    public string? Not { get; set; }

    [Display(Name = "Fotoğraf (isteğe bağlı)")]
    public IFormFile? Fotograf { get; set; }

    public bool FotografVar { get; set; }

    public DateTime Tarih { get; set; } = DateTime.Now;

    public string BeslemeNoktasiAdi { get; set; } = "";
}

public record KayitFotografi(string Tur, byte[] Icerik);
