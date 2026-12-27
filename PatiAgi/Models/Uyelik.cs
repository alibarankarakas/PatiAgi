using System.ComponentModel.DataAnnotations;

namespace PatiAgi.Models;

public class UyeOlFormu : Gonullu
{
    [Display(Name = "Parola")]
    [Required(ErrorMessage = "Parola zorunludur.")]
    [StringLength(64, MinimumLength = 8, ErrorMessage = "Parola 8-64 karakter olmalıdır.")]
    public string Sifre { get; set; } = "";

    [Display(Name = "Parola (tekrar)")]
    [Required(ErrorMessage = "Parolayı tekrar giriniz.")]
    [Compare(nameof(Sifre), ErrorMessage = "Parolalar aynı değil.")]
    public string SifreTekrar { get; set; } = "";
}

public class ProfilFormu : Gonullu
{
    [Display(Name = "Mevcut parola")]
    public string? MevcutSifre { get; set; }

    [Display(Name = "Yeni parola")]
    [StringLength(64, MinimumLength = 8, ErrorMessage = "Parola 8-64 karakter olmalıdır.")]
    public string? YeniSifre { get; set; }

    [Display(Name = "Yeni parola (tekrar)")]
    [Compare(nameof(YeniSifre), ErrorMessage = "Parolalar aynı değil.")]
    public string? YeniSifreTekrar { get; set; }
}

// sp_gonullu_guncelle prosedürünün döndürdüğü değerler
public enum ProfilSonucu
{
    EPostaKullaniliyor = -2,
    ParolaYanlis = -1,
    UyeYok = 0,
    Guncellendi = 1
}

public class UyeIletisim
{
    public string EPosta { get; set; } = "";
    public string? Telefon { get; set; }
}

public class SifremiUnuttumFormu
{
    [Display(Name = "E-posta")]
    [Required(ErrorMessage = "E-posta zorunludur.")]
    [EmailAddress(ErrorMessage = "Geçerli bir e-posta giriniz.")]
    public string EPosta { get; set; } = "";
}

public class SifreSifirlaFormu
{
    [Required(ErrorMessage = "Bağlantı geçersiz.")]
    public string Jeton { get; set; } = "";

    [Display(Name = "Yeni parola")]
    [Required(ErrorMessage = "Parola zorunludur.")]
    [StringLength(64, MinimumLength = 8, ErrorMessage = "Parola 8-64 karakter olmalıdır.")]
    public string YeniSifre { get; set; } = "";

    [Display(Name = "Yeni parola (tekrar)")]
    [Required(ErrorMessage = "Parolayı tekrar giriniz.")]
    [Compare(nameof(YeniSifre), ErrorMessage = "Parolalar aynı değil.")]
    public string YeniSifreTekrar { get; set; } = "";
}

public class GirisFormu
{
    [Display(Name = "E-posta")]
    [Required(ErrorMessage = "E-posta zorunludur.")]
    public string EPosta { get; set; } = "";

    [Display(Name = "Parola")]
    [Required(ErrorMessage = "Parola zorunludur.")]
    public string Sifre { get; set; } = "";

    [Display(Name = "Beni hatırla")]
    public bool BeniHatirla { get; set; }

    // Giriş gerektiren sayfadan gelindiyse girişten sonra oraya dönülür.
    public string? DonusAdresi { get; set; }
}