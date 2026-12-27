using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using PatiAgi.Helpers;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class BeslemeKaydiController : Controller
{
    private readonly IVeriDeposu _depo;

    public BeslemeKaydiController(IVeriDeposu depo) => _depo = depo;

    public IActionResult Index() => View(_depo.BeslemeKayitlariniGetir());

    [HttpGet]
    [Authorize]
    public IActionResult Ekle(int? noktaId)
    {
        NoktalariDoldur(noktaId);
        return View(new BeslemeKaydi { BeslemeNoktasiId = noktaId ?? 0 });
    }

    [HttpPost]
    [Authorize]
    [ValidateAntiForgeryToken]
    public IActionResult Ekle(BeslemeKaydi model)
    {
        ModelState.Remove(nameof(model.GonulluAdi)); // Ad formdan değil, oturumdan gelir
        model.GonulluAdi = User.Identity!.Name!;

        if (!model.MamaKonuldu && !model.SuKonuldu)
            ModelState.AddModelError(string.Empty, "Mama veya sudan en az birini işaretlemelisin.");

        if (model.BeslemeNoktasiId > 0 && _depo.NoktaGetir(model.BeslemeNoktasiId) is null)
            ModelState.AddModelError(nameof(model.BeslemeNoktasiId), "Seçilen nokta bulunamadı.");

        if (!ModelState.IsValid)
        {
            NoktalariDoldur(model.BeslemeNoktasiId);
            return View(model);
        }

        _depo.BeslemeKaydiEkle(model, User.UyeId());
        TempData["Basari"] = $"Eline sağlık {model.GonulluAdi}! \"{model.BeslemeNoktasiAdi}\" tekrar yeşile döndü.";
        return RedirectToAction("Detay", "BeslemeNoktasi", new { id = model.BeslemeNoktasiId });
    }

    private void NoktalariDoldur(int? secili) =>
        ViewBag.Noktalar = new SelectList(
            _depo.NoktalariGetir().Select(n => new { n.Id, Metin = $"{n.Ad} ({n.Ilce}) - {n.Durum.GorunenAd()}" }),
            "Id", "Metin", secili);
}
