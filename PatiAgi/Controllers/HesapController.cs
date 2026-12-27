using System.Security.Cryptography;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using PatiAgi.Helpers;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class HesapController : Controller
{
    private readonly IVeriDeposu _depo;

    private readonly IEPostaGonderici _ePosta;
    private readonly IConfiguration _ayarlar;
    private readonly ILogger<HesapController> _gunluk;

    public HesapController(IVeriDeposu depo, IEPostaGonderici ePosta, IConfiguration ayarlar, ILogger<HesapController> gunluk)
    {
        _depo = depo;
        _ePosta = ePosta;
        _ayarlar = ayarlar;
        _gunluk = gunluk;
    }

    [HttpGet]
    public IActionResult Giris(string? donusAdresi) => View(new GirisFormu { DonusAdresi = donusAdresi });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Giris(GirisFormu model)
    {
        if (!ModelState.IsValid) return View(model);

        var uye = _depo.GirisYap(model.EPosta, model.Sifre);
        if (uye is null)
        {
            ModelState.AddModelError(string.Empty, "E-posta veya parola hatalı.");
            return View(model);
        }

        await HttpContext.OturumAcAsync(uye, model.BeniHatirla);
        TempData["Basari"] = $"Hoş geldin {uye.AdSoyad}!";
        return Url.IsLocalUrl(model.DonusAdresi) ? LocalRedirect(model.DonusAdresi) : RedirectToAction("Index", "AnaSayfa");
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Cikis()
    {
        await HttpContext.SignOutAsync();
        TempData["Basari"] = "Çıkış yapıldı.";
        return RedirectToAction("Index", "AnaSayfa");
    }

    [HttpGet]
    [Authorize]
    public IActionResult Profil()
    {
        var profil = _depo.ProfilGetir(User.UyeId());
        return profil is null ? NotFound() : ProfilSayfasi(profil);
    }

    [HttpPost]
    [Authorize]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Profil(ProfilFormu model)
    {
        if (!ModelState.IsValid) return ProfilSayfasi(model);

        var uyeId = User.UyeId();
        switch (_depo.ProfilGuncelle(uyeId, model))
        {
            case ProfilSonucu.UyeYok:
                return NotFound();
            case ProfilSonucu.ParolaYanlis:
                ModelState.AddModelError(nameof(model.MevcutSifre),
                    "E-postanı veya parolanı değiştirmek için mevcut parolanı doğru yazmalısın.");
                return ProfilSayfasi(model);
            case ProfilSonucu.EPostaKullaniliyor:
                ModelState.AddModelError(nameof(model.EPosta), "Bu e-posta başka bir üyede kayıtlı.");
                return ProfilSayfasi(model);
        }

        // Ad ya da parola değişmiş olabilir; bu tarayıcıdaki oturum yeni bilgilerle sürer
        var oturum = await HttpContext.AuthenticateAsync();
        await HttpContext.OturumAcAsync(_depo.GonulluGetir(uyeId)!, oturum.Properties?.IsPersistent ?? false);
        TempData["Basari"] = "Bilgilerin güncellendi.";
        return RedirectToAction(nameof(Profil));
    }

    private ViewResult ProfilSayfasi(ProfilFormu model)
    {
        ViewBag.Ilceler = new SelectList(_depo.Ilceler);
        return View(nameof(Profil), model);
    }

    [HttpGet]
    public IActionResult SifremiUnuttum() => View(new SifremiUnuttumFormu());

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SifremiUnuttum(SifremiUnuttumFormu model)
    {
        if (!ModelState.IsValid) return View(model);

        // Adres istekten değil ayardan alınır; yoksa sahte Host başlığıyla bağlantı başka siteye yönlendirilebilir
        var siteAdresi = _ayarlar["SiteAdresi"]?.TrimEnd('/');
        if (!_ePosta.Hazir || string.IsNullOrEmpty(siteAdresi))
        {
            ModelState.AddModelError(string.Empty, "Şu anda e-posta gönderilemiyor. Lütfen site yöneticisine ulaş.");
            return View(model);
        }

        var jeton = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        if (_depo.SifirlamaBaslat(model.EPosta, jeton))
        {
            var baglanti = siteAdresi + Url.Action(nameof(SifreSifirla), new { jeton });
            try
            {
                await _ePosta.GonderAsync(model.EPosta.Trim(), "Pati Ağı parola yenileme",
                    $"Merhaba,\n\nYeni parola belirlemek için 30 dakika içinde bu bağlantıyı aç:\n{baglanti}\n\n" +
                    "Bunu sen istemediysen bu iletiyi yok sayabilirsin; parolan değişmez.\n\nPati Ağı");
            }
            catch (Exception hata)
            {
                _gunluk.LogError(hata, "Parola yenileme e-postası gönderilemedi.");
                ModelState.AddModelError(string.Empty, "E-posta gönderilemedi. Birkaç dakika sonra tekrar dene.");
                return View(model);
            }
        }

        // E-postanın kayıtlı olup olmadığı belli edilmez
        TempData["Basari"] = "Bu e-posta kayıtlıysa parola yenileme bağlantısı gönderildi. Gelen kutunu ve spam klasörünü kontrol et.";
        return RedirectToAction(nameof(Giris));
    }

    [HttpGet]
    public IActionResult SifreSifirla(string? jeton) =>
        string.IsNullOrEmpty(jeton)
            ? RedirectToAction(nameof(SifremiUnuttum))
            : View(new SifreSifirlaFormu { Jeton = jeton });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult SifreSifirla(SifreSifirlaFormu model)
    {
        if (!ModelState.IsValid) return View(model);

        if (!_depo.SifreSifirla(model.Jeton, model.YeniSifre))
        {
            ModelState.AddModelError(string.Empty, "Bağlantı geçersiz ya da süresi dolmuş. Yeni bir bağlantı iste.");
            return View(model);
        }

        TempData["Basari"] = "Parolan değişti. Yeni parolanla giriş yapabilirsin.";
        return RedirectToAction(nameof(Giris));
    }

    public IActionResult Yetkisiz()
    {
        Response.StatusCode = StatusCodes.Status403Forbidden;
        return View();
    }
}