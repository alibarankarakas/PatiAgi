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
        ModelState.Remove(nameof(model.GonulluAdi));
        model.GonulluAdi = User.Identity!.Name!;

        if (!model.MamaKonuldu && !model.SuKonuldu)
            ModelState.AddModelError(string.Empty, "Mama veya sudan en az birini işaretlemelisin.");

        if (model.BeslemeNoktasiId > 0 && _depo.NoktaGetir(model.BeslemeNoktasiId) is null)
            ModelState.AddModelError(nameof(model.BeslemeNoktasiId), "Seçilen nokta bulunamadı.");

        var fotograf = ModelState.FotografiOku(nameof(model.Fotograf), model.Fotograf);

        if (!ModelState.IsValid)
        {
            NoktalariDoldur(model.BeslemeNoktasiId);
            return View(model);
        }

        _depo.BeslemeKaydiEkle(model, User.UyeId(), fotograf?.Tur, fotograf?.Icerik);
        TempData["Basari"] = $"Eline sağlık {model.GonulluAdi}! \"{model.BeslemeNoktasiAdi}\" tekrar yeşile döndü.";
        return RedirectToAction("Detay", "BeslemeNoktasi", new { id = model.BeslemeNoktasiId });
    }

    [ResponseCache(Duration = 300, Location = ResponseCacheLocation.Client)]
    public IActionResult Foto(int id)
    {
        var fotograf = _depo.FotografGetir(id);
        if (fotograf is null) return NotFound();

        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return File(fotograf.Icerik, fotograf.Tur);
    }

    [HttpPost]
    [Authorize(Roles = Oturum.Admin)]
    [ValidateAntiForgeryToken]
    public IActionResult FotoSil(int id)
    {
        if (!_depo.FotografSil(id)) return NotFound();

        TempData["Basari"] = "Fotoğraf silindi, besleme kaydı duruyor.";
        return RedirectToAction(nameof(Index));
    }

    private void NoktalariDoldur(int? secili) =>
        ViewBag.Noktalar = new SelectList(
            _depo.NoktalariGetir().Select(n => new { n.Id, Metin = $"{n.Ad} ({n.Ilce}) - {n.Durum.GorunenAd()}" }),
            "Id", "Metin", secili);
}
