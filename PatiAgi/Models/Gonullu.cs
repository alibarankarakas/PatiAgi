using System.ComponentModel.DataAnnotations;

namespace PatiAgi.Models;

public enum UygunZaman
{
    [Display(Name = "Sabah")] Sabah,
    [Display(Name = "Öğle")] Ogle,
    [Display(Name = "Akşam")] Aksam
}

public class Gonullu
{
    public int Id { get; set; }

    [Display(Name = "Ad Soyad")]
    [Required(ErrorMessage = "Ad soyad zorunludur.")]
    [StringLength(50, MinimumLength = 3, ErrorMessage = "Ad soyad 3-50 karakter olmalıdır.")]
    public string AdSoyad { get; set; } = "";

    [Display(Name = "E-posta")]
    [Required(ErrorMessage = "E-posta zorunludur.")]
    [EmailAddress(ErrorMessage = "Geçerli bir e-posta giriniz.")]
    [StringLength(254, ErrorMessage = "E-posta en fazla 254 karakter olabilir.")]
    public string EPosta { get; set; } = "";

    [Display(Name = "Telefon")]
    [Phone(ErrorMessage = "Geçerli bir telefon numarası giriniz.")]
    [StringLength(25, ErrorMessage = "Telefon en fazla 25 karakter olabilir.")]
    public string? Telefon { get; set; }

    [Display(Name = "Sorumlu Olmak İstediğin İlçe")]
    [Required(ErrorMessage = "Lütfen bir ilçe seçiniz.")]
    public string Ilce { get; set; } = "";

    [Display(Name = "Uygun Olduğun Zaman")]
    public UygunZaman UygunOlduguZaman { get; set; }

    [Display(Name = "Aracım var, mama taşıyabilirim")]
    public bool AraciVar { get; set; }

    [Display(Name = "Kısaca Kendinden Bahset")]
    [StringLength(250)]
    public string? Hakkinda { get; set; }

    public DateTime KatilimTarihi { get; set; } = DateTime.Now;

    public string Rol { get; set; } = "Uye";

    public string BasHarfler =>
        string.Concat(AdSoyad.Split(' ', StringSplitOptions.RemoveEmptyEntries)
                             .Take(2).Select(s => char.ToUpper(s[0])));
}
