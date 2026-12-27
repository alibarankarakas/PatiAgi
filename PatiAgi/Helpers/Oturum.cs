using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using PatiAgi.Models;
using PatiAgi.Services;

namespace PatiAgi.Helpers;

public static class Oturum
{
    public const string Admin = "Admin";
    private const string Surum = "surum";

    public static int UyeId(this ClaimsPrincipal kullanici) =>
        int.Parse(kullanici.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public static Task OturumAcAsync(this HttpContext http, Gonullu uye, bool beniHatirla)
    {
        var depo = http.RequestServices.GetRequiredService<IVeriDeposu>();
        var kimlik = new ClaimsIdentity(new[]
        {
            new Claim(ClaimTypes.NameIdentifier, uye.Id.ToString()),
            new Claim(ClaimTypes.Name, uye.AdSoyad),
            new Claim(ClaimTypes.Role, uye.Rol),
            new Claim(Surum, depo.OturumSurumu(uye.Id) ?? "")
        }, CookieAuthenticationDefaults.AuthenticationScheme);

        return http.SignInAsync(new ClaimsPrincipal(kimlik),
            new AuthenticationProperties { IsPersistent = beniHatirla });
    }

    // Silinen, rolü ya da parolası değişen üyenin açık oturumu hemen kapanır.
    public static async Task UyeyiDogrula(CookieValidatePrincipalContext context)
    {
        var depo = context.HttpContext.RequestServices.GetRequiredService<IVeriDeposu>();
        var uye = depo.GonulluGetir(context.Principal!.UyeId());
        if (uye is null || !context.Principal!.IsInRole(uye.Rol)
            || context.Principal!.FindFirstValue(Surum) is not { } surum || surum != depo.OturumSurumu(uye.Id))
        {
            context.RejectPrincipal();
            await context.HttpContext.SignOutAsync();
        }
    }
}