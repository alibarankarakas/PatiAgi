using PatiAgi.Models;

namespace PatiAgi.Services;

public interface IVeriDeposu
{
    IReadOnlyList<string> Ilceler { get; }

    List<BeslemeNoktasi> NoktalariGetir();
    BeslemeNoktasi? NoktaGetir(int id);
    void NoktaEkle(BeslemeNoktasi nokta, int uyeId, string? fotografTuru, byte[]? fotograf);
    KayitFotografi? NoktaFotografiGetir(int noktaId);
    bool NoktaGuncelle(BeslemeNoktasi nokta);
    bool NoktaSil(int id);

    List<BeslemeKaydi> BeslemeKayitlariniGetir(int? noktaId = null);
    void BeslemeKaydiEkle(BeslemeKaydi kayit, int uyeId, string? fotografTuru, byte[]? fotograf);
    KayitFotografi? FotografGetir(int kayitId);
    bool FotografSil(int kayitId);

    List<Gonullu> GonulluleriGetir();
    Gonullu? GonulluGetir(int id);
    bool EPostaKayitliMi(string ePosta);
    Gonullu? GirisYap(string ePosta, string sifre);
    void GonulluEkle(UyeOlFormu uye);
    bool GonulluSil(int id);

    ProfilFormu? ProfilGetir(int id);
    ProfilSonucu ProfilGuncelle(int id, ProfilFormu profil);
    string? OturumSurumu(int id);
    bool SifirlamaBaslat(string ePosta, string jeton);
    bool SifreSifirla(string jeton, string yeniSifre);
}
