using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using PatiAgi.Helpers;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class GonulluController : Controller
{
    private readonly IVeriDeposu _depo;

    public GonulluController(IVeriDeposu depo) => _depo = depo;

    public IActionResult Index()
    {
        var beslemeKayitlari = _depo.BeslemeKayitlariniGetir();
        var liste = _depo.GonulluleriGetir()
            .Select(g => new GonulluListeOgesi
            {
                Gonullu = g,
                BeslemeSayisi = beslemeKayitlari.Count(k =>
                    string.Equals(k.GonulluAdi.Trim(), g.AdSoyad.Trim(), StringComparison.OrdinalIgnoreCase))
            })
            .OrderByDescending(x => x.BeslemeSayisi)
            .ThenBy(x => x.Gonullu.KatilimTarihi)
            .ToList();

        return View(liste);
    }

    [HttpGet]
    public IActionResult KayitOl()
    {
        ViewBag.Ilceler = new SelectList(_depo.Ilceler);
        return View(new UyeOlFormu());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> KayitOl(UyeOlFormu model)
    {
        if (ModelState.IsValid && _depo.EPostaKayitliMi(model.EPosta))
            ModelState.AddModelError(nameof(model.EPosta), "Bu e-posta ile zaten kayıt olunmuş.");

        if (!ModelState.IsValid)
        {
            ViewBag.Ilceler = new SelectList(_depo.Ilceler);
            return View(model);
        }

        _depo.GonulluEkle(model);
        // Rol formdan değil, veritabanından okunur
        await HttpContext.OturumAcAsync(_depo.GonulluGetir(model.Id)!, beniHatirla: false);
        TempData["Basari"] = $"Aramıza hoş geldin {model.AdSoyad}! 🐾";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    [Authorize(Roles = Oturum.Admin)]
    public IActionResult Sil(int id)
    {
        var gonullu = _depo.GonulluGetir(id);
        return gonullu is null || gonullu.Rol == Oturum.Admin ? NotFound() : View(gonullu);
    }

    [HttpPost, ActionName("Sil")]
    [Authorize(Roles = Oturum.Admin)]
    [ValidateAntiForgeryToken]
    public IActionResult SilOnay(int id)
    {
        var gonullu = _depo.GonulluGetir(id);
        if (gonullu is null || !_depo.GonulluSil(id)) return NotFound();

        TempData["Basari"] = $"{gonullu.AdSoyad} üyelikten silindi.";
        return RedirectToAction(nameof(Index));
    }
}
