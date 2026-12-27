using System.Data;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using NpgsqlTypes;
using PatiAgi.Data;
using PatiAgi.Models;

namespace PatiAgi.Services;

public class VeriDeposu : IVeriDeposu
{
    private readonly PatiAgiDbContext _db;

    public VeriDeposu(PatiAgiDbContext db) => _db = db;

    public IReadOnlyList<string> Ilceler =>
        _db.Database.SqlQuery<string>($"SELECT ad FROM ilceler ORDER BY ad").ToList();


    public List<BeslemeNoktasi> NoktalariGetir() =>
        _db.BeslemeNoktalari.AsNoTracking().ToList()
           .OrderByDescending(n => n.DoldurmadanBeriGecenSaat)
           .ToList();

    public BeslemeNoktasi? NoktaGetir(int id) =>
        _db.BeslemeNoktalari.AsNoTracking().FirstOrDefault(n => n.Id == id);

    public void NoktaEkle(BeslemeNoktasi nokta, int uyeId) =>
        nokta.Id = ProsedurCagir("sp_nokta_ekle", nokta.Ad, nokta.Ilce, nokta.Adres, nokta.Tur.ToString(),
            nokta.Notlar, uyeId, nokta.SimdiDolduruldu);

    public bool NoktaGuncelle(BeslemeNoktasi nokta) =>
        ProsedurCagir("sp_nokta_guncelle", nokta.Id, nokta.Ad, nokta.Ilce, nokta.Adres, nokta.Tur.ToString(),
            nokta.Notlar, nokta.SimdiDolduruldu) > 0;

    public bool NoktaSil(int id) => ProsedurCagir("sp_nokta_sil", id) > 0;


    public List<BeslemeKaydi> BeslemeKayitlariniGetir(int? noktaId = null) =>
        _db.BeslemeKayitlari.AsNoTracking()
           .Where(k => noktaId == null || k.BeslemeNoktasiId == noktaId)
           .OrderByDescending(k => k.Tarih)
           .ToList();

    public void BeslemeKaydiEkle(BeslemeKaydi kayit, int uyeId)
    {
        kayit.Id = ProsedurCagir("sp_besleme_kaydi_ekle", kayit.BeslemeNoktasiId, uyeId,
            kayit.MamaKonuldu, kayit.SuKonuldu, kayit.Not);
        kayit.BeslemeNoktasiAdi = NoktaGetir(kayit.BeslemeNoktasiId)?.Ad ?? "";
    }


    public List<YaraliBildirimi> BildirimleriGetir() =>
        _db.YaraliBildirimleri.AsNoTracking().OrderByDescending(b => b.BildirimTarihi).ToList();

    public YaraliBildirimi? BildirimGetir(int id) =>
        _db.YaraliBildirimleri.AsNoTracking().FirstOrDefault(b => b.Id == id);

    public void BildirimEkle(YaraliBildirimi bildirim) =>
        bildirim.Id = ProsedurCagir("sp_bildirim_ekle", bildirim.Hayvan.ToString(), bildirim.Ciddiyet.ToString(),
            bildirim.Aciklama, bildirim.Ilce, bildirim.KonumTarifi, bildirim.BildirenKisi, bildirim.BildirenTelefon);

    public bool BildirimSil(int id) => ProsedurCagir("sp_bildirim_sil", id) > 0;


    public List<Gonullu> GonulluleriGetir() =>
        _db.Gonulluler.AsNoTracking().OrderByDescending(g => g.KatilimTarihi).ToList();

    public Gonullu? GonulluGetir(int id) =>
        _db.Gonulluler.AsNoTracking().FirstOrDefault(g => g.Id == id);

    public bool EPostaKayitliMi(string ePosta) =>
        _db.Database.SqlQuery<bool>($"SELECT fn_eposta_kayitli_mi({ePosta}) AS \"Value\"").Single();

    public Gonullu? GirisYap(string ePosta, string sifre)
    {
        var id = _db.Database.SqlQuery<int?>($"SELECT fn_giris({ePosta}, {sifre}) AS \"Value\"").Single();
        return id is null ? null : GonulluGetir(id.Value);
    }

    public void GonulluEkle(UyeOlFormu uye) =>
        uye.Id = ProsedurCagir("sp_gonullu_ekle", uye.AdSoyad, uye.EPosta, uye.Telefon, uye.Ilce,
            uye.UygunOlduguZaman.ToString(), uye.AraciVar, uye.Hakkinda, uye.Sifre);

    public bool GonulluSil(int id) => ProsedurCagir("sp_gonullu_sil", id) > 0;

    // View e-posta ve telefonu maskeler; üyenin kendi sayfası için gerçek değerler ayrıca okunur.
    public ProfilFormu? ProfilGetir(int id)
    {
        var uye = GonulluGetir(id);
        var iletisim = _db.Database.SqlQuery<UyeIletisim>(
            $"SELECT eposta AS \"EPosta\", telefon AS \"Telefon\" FROM fn_uye_iletisim({id})").SingleOrDefault();
        if (uye is null || iletisim is null) return null;

        return new ProfilFormu
        {
            AdSoyad = uye.AdSoyad,
            EPosta = iletisim.EPosta,
            Telefon = iletisim.Telefon,
            Ilce = uye.Ilce,
            UygunOlduguZaman = uye.UygunOlduguZaman,
            AraciVar = uye.AraciVar,
            Hakkinda = uye.Hakkinda
        };
    }

    public ProfilSonucu ProfilGuncelle(int id, ProfilFormu profil) =>
        (ProfilSonucu)ProsedurCagir("sp_gonullu_guncelle", id, profil.AdSoyad, profil.EPosta, profil.Telefon,
            profil.Ilce, profil.UygunOlduguZaman.ToString(), profil.AraciVar, profil.Hakkinda,
            profil.MevcutSifre, profil.YeniSifre);

    public string? OturumSurumu(int id) =>
        _db.Database.SqlQuery<string?>($"SELECT fn_oturum_surumu({id}) AS \"Value\"").Single();

    public bool SifirlamaBaslat(string ePosta, string jeton) =>
        ProsedurCagir("sp_sifirlama_baslat", ePosta, jeton) > 0;

    public bool SifreSifirla(string jeton, string yeniSifre) =>
        ProsedurCagir("sp_sifre_sifirla", jeton, yeniSifre) > 0;


    // Prosedürlerin son parametresi INOUT'tur: yeni kaydın numarasını ya da etkilenen satır sayısını döndürür.
    private int ProsedurCagir(string prosedur, params object?[] degerler)
    {
        var parametreler = degerler
            .Select((deger, i) => new NpgsqlParameter($"p{i}", deger ?? DBNull.Value))
            .ToList();
        var sonuc = new NpgsqlParameter("sonuc", NpgsqlDbType.Integer)
        {
            Direction = ParameterDirection.InputOutput,
            Value = DBNull.Value
        };
        parametreler.Add(sonuc);

        var yerler = string.Join(", ", parametreler.Select(p => "@" + p.ParameterName));
#pragma warning disable EF1002 // Prosedür adı koddan gelir; kullanıcı verisi yalnızca parametrelerle gönderilir.
        _db.Database.ExecuteSqlRaw($"CALL {prosedur}({yerler})", parametreler);
#pragma warning restore EF1002
        return (int)sonuc.Value!;
    }
}