using Microsoft.AspNetCore.Mvc;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.ViewComponents;

public class BekleyenNoktalarViewComponent : ViewComponent
{
    private readonly IVeriDeposu _depo;

    public BekleyenNoktalarViewComponent(IVeriDeposu depo) => _depo = depo;

    public IViewComponentResult Invoke(int enFazla = 4, string? ilce = null)
    {
        var noktalar = _depo.NoktalariGetir()
            .Where(n => n.Durum != NoktaDurumu.Dolu)
            .Where(n => string.IsNullOrEmpty(ilce) || n.Ilce == ilce)
            .Take(enFazla)
            .ToList();

        return View(noktalar);
    }
}
