using System.Net;
using System.Net.Mail;

namespace PatiAgi.Services;

public interface IEPostaGonderici
{
    bool Hazir { get; }
    Task GonderAsync(string alici, string konu, string metin);
}

public class EPostaGonderici : IEPostaGonderici
{
    private readonly IConfiguration _ayarlar;
    private readonly IHostEnvironment _ortam;
    private readonly ILogger<EPostaGonderici> _gunluk;

    public EPostaGonderici(IConfiguration ayarlar, IHostEnvironment ortam, ILogger<EPostaGonderici> gunluk)
    {
        _ayarlar = ayarlar.GetSection("EPosta");
        _ortam = ortam;
        _gunluk = gunluk;
    }

    private bool SmtpVar => !string.IsNullOrWhiteSpace(_ayarlar["Sunucu"]);

    public bool Hazir => SmtpVar || _ortam.IsDevelopment();

    public async Task GonderAsync(string alici, string konu, string metin)
    {
        if (!SmtpVar)
        {
            if (!_ortam.IsDevelopment()) throw new InvalidOperationException("E-posta sunucusu ayarlanmamış.");
            _gunluk.LogWarning("SMTP ayarlı değil, e-posta gönderilmedi.\nKime: {Alici}\nKonu: {Konu}\n{Metin}", alici, konu, metin);
            return;
        }

        var kullanici = _ayarlar["Kullanici"]!;
        using var istemci = new SmtpClient(_ayarlar["Sunucu"], _ayarlar.GetValue("Port", 587))
        {
            EnableSsl = true,
            Credentials = new NetworkCredential(kullanici, _ayarlar["Sifre"])
        };
        using var ileti = new MailMessage(new MailAddress(kullanici, "Pati Ağı"), new MailAddress(alici))
        {
            Subject = konu,
            Body = metin
        };
        using var sure = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        await istemci.SendMailAsync(ileti, sure.Token);
    }
}
