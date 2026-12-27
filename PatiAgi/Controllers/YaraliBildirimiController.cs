using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using PatiAgi.Helpers;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class YaraliBildirimiController : Controller
{
    private readonly IVeriDeposu _depo;

    public YaraliBildirimiController(IVeriDeposu depo) => _depo = depo;

    public IActionResult Index() => View(_depo.BildirimleriGetir());

    public IActionResult Detay(int id)
    {
        var bildirim = _depo.BildirimGetir(id);
        return bildirim is null ? NotFound() : View(bildirim);
    }

    [HttpGet]
    public IActionResult Ekle()
    {
        IlceleriDoldur();
        return View(new YaraliBildirimi { BildirenKisi = User.Identity?.Name ?? "" });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Ekle(YaraliBildirimi model)
    {
        if (!ModelState.IsValid)
        {
            IlceleriDoldur();
            return View(model);
        }

        _depo.BildirimEkle(model);
        TempData["Basari"] = "Bildiriminiz alındı. Bölgedeki gönüllüler bilgilendirilecek.";
        return RedirectToAction(nameof(Detay), new { id = model.Id });
    }


    [HttpGet]
    [Authorize(Roles = Oturum.Admin)]
    public IActionResult Sil(int id)
    {
        var bildirim = _depo.BildirimGetir(id);
        return bildirim is null ? NotFound() : View(bildirim);
    }

    [HttpPost, ActionName("Sil")]
    [Authorize(Roles = Oturum.Admin)]
    [ValidateAntiForgeryToken]
    public IActionResult SilOnay(int id)
    {
        if (!_depo.BildirimSil(id)) return NotFound();

        TempData["Basari"] = "Yaralı hayvan bildirimi silindi.";
        return RedirectToAction(nameof(Index));
    }

    private void IlceleriDoldur() =>
        ViewBag.Ilceler = new SelectList(_depo.Ilceler);
}
