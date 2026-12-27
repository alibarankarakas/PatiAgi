namespace PatiAgi.Models;

public class AnaSayfaViewModel
{
    public List<BeslemeNoktasi> Noktalar { get; set; } = new();
    public List<BeslemeKaydi> SonBeslemeKayitlari { get; set; } = new();
    public List<YaraliBildirimi> SonBildirimler { get; set; } = new();
    public int GonulluSayisi { get; set; }
    public int BugunkuBeslemeSayisi { get; set; }
    public int AcikBildirimSayisi { get; set; }
}

public class BeslemeNoktasiListeViewModel
{
    public List<BeslemeNoktasi> Noktalar { get; set; } = new();
    public IReadOnlyList<string> Ilceler { get; set; } = Array.Empty<string>();
    public string? Ilce { get; set; }
    public NoktaDurumu? Durum { get; set; }
}

public class BeslemeNoktasiDetayViewModel
{
    public BeslemeNoktasi Nokta { get; set; } = null!;
    public List<BeslemeKaydi> BeslemeKayitlari { get; set; } = new();
}

public class GonulluListeOgesi
{
    public Gonullu Gonullu { get; set; } = null!;
    public int BeslemeSayisi { get; set; }
}
