using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using PatiAgi.Helpers;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class BeslemeNoktasiController : Controller
{
    private readonly IVeriDeposu _depo;

    public BeslemeNoktasiController(IVeriDeposu depo) => _depo = depo;

    public IActionResult Index(string? ilce, NoktaDurumu? durum)
    {
        var noktalar = _depo.NoktalariGetir()
            .Where(n => string.IsNullOrEmpty(ilce) || n.Ilce == ilce)
            .Where(n => durum is null || n.Durum == durum)
            .ToList();

        return View(new BeslemeNoktasiListeViewModel
        {
            Noktalar = noktalar,
            Ilceler = _depo.Ilceler,
            Ilce = ilce,
            Durum = durum
        });
    }

    public IActionResult Detay(int id)
    {
        var nokta = _depo.NoktaGetir(id);
        if (nokta is null) return NotFound();

        return View(new BeslemeNoktasiDetayViewModel
        {
            Nokta = nokta,
            BeslemeKayitlari = _depo.BeslemeKayitlariniGetir(id)
        });
    }

    [ResponseCache(Duration = 300, Location = ResponseCacheLocation.Client)]
    public IActionResult Foto(int id)
    {
        var fotograf = _depo.NoktaFotografiGetir(id);
        if (fotograf is null) return NotFound();

        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return File(fotograf.Icerik, fotograf.Tur);
    }

    [HttpGet]
    [Authorize]
    public IActionResult Ekle()
    {
        IlceleriDoldur();
        return View(new BeslemeNoktasi { SimdiDolduruldu = true });
    }

    [HttpPost]
    [Authorize]
    [ValidateAntiForgeryToken]
    public IActionResult Ekle(BeslemeNoktasi model)
    {
        ModelState.Remove(nameof(model.EkleyenGonullu));
        model.EkleyenGonullu = User.Identity!.Name!;
        var fotograf = ModelState.FotografiOku(nameof(model.Fotograf), model.Fotograf);

        if (!ModelState.IsValid)
        {
            IlceleriDoldur();
            return View(model);
        }

        _depo.NoktaEkle(model, User.UyeId(), fotograf?.Tur, fotograf?.Icerik);
        TempData["Basari"] = $"\"{model.Ad}\" besleme noktası eklendi. Teşekkürler {model.EkleyenGonullu}!";
        return RedirectToAction(nameof(Detay), new { id = model.Id });
    }


    [HttpGet]
    [Authorize]
    public IActionResult Duzenle(int id)
    {
        var nokta = _depo.NoktaGetir(id);
        if (nokta is null) return NotFound();

        IlceleriDoldur();
        return View(nokta);
    }

    [HttpPost]
    [Authorize]
    [ValidateAntiForgeryToken]
    public IActionResult Duzenle(int id, BeslemeNoktasi model)
    {
        if (id != model.Id) return BadRequest();
        ModelState.Remove(nameof(model.EkleyenGonullu));

        if (!ModelState.IsValid)
        {
            IlceleriDoldur();
            return View(model);
        }

        if (!_depo.NoktaGuncelle(model)) return NotFound();

        TempData["Basari"] = $"\"{model.Ad}\" besleme noktası güncellendi.";
        return RedirectToAction(nameof(Detay), new { id = model.Id });
    }


    [HttpGet]
    [Authorize(Roles = Oturum.Admin)]
    public IActionResult Sil(int id)
    {
        var nokta = _depo.NoktaGetir(id);
        if (nokta is null) return NotFound();

        ViewBag.BeslemeSayisi = _depo.BeslemeKayitlariniGetir(id).Count;
        return View(nokta);
    }

    [HttpPost, ActionName("Sil")]
    [Authorize(Roles = Oturum.Admin)]
    [ValidateAntiForgeryToken]
    public IActionResult SilOnay(int id)
    {
        var nokta = _depo.NoktaGetir(id);
        if (nokta is null || !_depo.NoktaSil(id)) return NotFound();

        TempData["Basari"] = $"\"{nokta.Ad}\" besleme noktası silindi.";
        return RedirectToAction(nameof(Index));
    }

    private void IlceleriDoldur() =>
        ViewBag.Ilceler = new SelectList(_depo.Ilceler);
}
