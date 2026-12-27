using Microsoft.AspNetCore.Mvc;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Controllers;

public class AnaSayfaController : Controller
{
    private readonly IVeriDeposu _depo;

    public AnaSayfaController(IVeriDeposu depo) => _depo = depo;

    public IActionResult Index()
    {
        var beslemeKayitlari = _depo.BeslemeKayitlariniGetir();
        var bildirimler = _depo.BildirimleriGetir();

        var model = new AnaSayfaViewModel
        {
            Noktalar = _depo.NoktalariGetir(),
            SonBeslemeKayitlari = beslemeKayitlari.Take(5).ToList(),
            SonBildirimler = bildirimler.Take(3).ToList(),
            GonulluSayisi = _depo.GonulluleriGetir().Count,
            BugunkuBeslemeSayisi = beslemeKayitlari.Count(k => k.Tarih.Date == DateTime.Today),
            AcikBildirimSayisi = bildirimler.Count(b => b.Durum != BildirimDurumu.Cozuldu)
        };
        return View(model);
    }

    public IActionResult Hakkinda() => View();
}
