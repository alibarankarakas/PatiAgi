using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.EntityFrameworkCore;
using PatiAgi.Data;
using PatiAgi.Helpers;
using PatiAgi.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();

// Parola depoya girmesin diye bağlantı bilgisi "dotnet user-secrets" içinde durur (Veritabani/kur.ps1 yazar).
var baglanti = builder.Configuration.GetConnectionString("PatiAgi")
    ?? throw new InvalidOperationException("Veritabanı bağlantısı bulunamadı. Önce Veritabani/kur.ps1 dosyasını çalıştırın.");
builder.Services.AddDbContext<PatiAgiDbContext>(options => options.UseNpgsql(baglanti));
builder.Services.AddScoped<IVeriDeposu, VeriDeposu>();
builder.Services.AddSingleton<IEPostaGonderici, EPostaGonderici>();

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Hesap/Giris";
        options.AccessDeniedPath = "/Hesap/Yetkisiz";
        options.ReturnUrlParameter = "donusAdresi";
        options.Events.OnValidatePrincipal = Oturum.UyeyiDogrula;
    });

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/AnaSayfa/Index");
}

app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=AnaSayfa}/{action=Index}/{id?}");

app.Run();