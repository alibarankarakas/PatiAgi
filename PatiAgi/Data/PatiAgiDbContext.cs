using Microsoft.EntityFrameworkCore;
using PatiAgi.Models;

namespace PatiAgi.Data;

// Site tablolara doğrudan erişemez: view'lerden okur, yazma işlemleri VeriDeposu'nda prosedür çağırır.
public class PatiAgiDbContext : DbContext
{
    public PatiAgiDbContext(DbContextOptions<PatiAgiDbContext> options) : base(options) { }

    public DbSet<BeslemeNoktasi> BeslemeNoktalari => Set<BeslemeNoktasi>();
    public DbSet<BeslemeKaydi> BeslemeKayitlari => Set<BeslemeKaydi>();
    public DbSet<YaraliBildirimi> YaraliBildirimleri => Set<YaraliBildirimi>();
    public DbSet<Gonullu> Gonulluler => Set<Gonullu>();

    protected override void ConfigureConventions(ModelConfigurationBuilder ayarlar) =>
        ayarlar.Properties<DateTime>().HaveColumnType("timestamp without time zone");

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<BeslemeNoktasi>(e =>
        {
            e.ToView("vw_nokta_durumlari");
            e.Ignore(n => n.SimdiDolduruldu);
            e.Property(n => n.Id).HasColumnName("nokta_id");
            e.Property(n => n.Ad).HasColumnName("ad");
            e.Property(n => n.Ilce).HasColumnName("ilce");
            e.Property(n => n.Adres).HasColumnName("adres");
            e.Property(n => n.Tur).HasColumnName("tur").HasConversion<string>();
            e.Property(n => n.Notlar).HasColumnName("notlar");
            e.Property(n => n.EkleyenGonullu).HasColumnName("ekleyen");
            e.Property(n => n.EklenmeTarihi).HasColumnName("eklenme_tarihi");
            e.Property(n => n.SonDoldurmaTarihi).HasColumnName("son_doldurma_tarihi");
        });

        modelBuilder.Entity<BeslemeKaydi>(e =>
        {
            e.ToView("vw_besleme_gecmisi");
            e.Property(k => k.Id).HasColumnName("kayit_id");
            e.Property(k => k.BeslemeNoktasiId).HasColumnName("nokta_id");
            e.Property(k => k.BeslemeNoktasiAdi).HasColumnName("nokta_adi");
            e.Property(k => k.GonulluAdi).HasColumnName("ad_soyad");
            e.Property(k => k.MamaKonuldu).HasColumnName("mama_konuldu");
            e.Property(k => k.SuKonuldu).HasColumnName("su_konuldu");
            e.Property(k => k.Not).HasColumnName("aciklama");
            e.Property(k => k.Tarih).HasColumnName("tarih");
        });

        modelBuilder.Entity<YaraliBildirimi>(e =>
        {
            e.ToView("vw_bildirim_maskeli");
            e.Property(b => b.Id).HasColumnName("bildirim_id");
            e.Property(b => b.Hayvan).HasColumnName("hayvan").HasConversion<string>();
            e.Property(b => b.Ciddiyet).HasColumnName("ciddiyet").HasConversion<string>();
            e.Property(b => b.Aciklama).HasColumnName("aciklama");
            e.Property(b => b.Ilce).HasColumnName("ilce");
            e.Property(b => b.KonumTarifi).HasColumnName("konum_tarifi");
            e.Property(b => b.BildirenKisi).HasColumnName("bildiren");
            e.Property(b => b.BildirenTelefon).HasColumnName("telefon");
            e.Property(b => b.Durum).HasColumnName("durum").HasConversion<string>();
            e.Property(b => b.BildirimTarihi).HasColumnName("bildirim_tarihi");
        });

        modelBuilder.Entity<Gonullu>(e =>
        {
            e.ToView("vw_gonullu_maskeli");
            e.Property(g => g.Id).HasColumnName("gonullu_id");
            e.Property(g => g.AdSoyad).HasColumnName("ad_soyad");
            e.Property(g => g.EPosta).HasColumnName("eposta");
            e.Property(g => g.Telefon).HasColumnName("telefon");
            e.Property(g => g.Ilce).HasColumnName("ilce");
            e.Property(g => g.UygunOlduguZaman).HasColumnName("uygun_zaman").HasConversion<string>();
            e.Property(g => g.AraciVar).HasColumnName("araci_var");
            e.Property(g => g.Hakkinda).HasColumnName("hakkinda");
            e.Property(g => g.KatilimTarihi).HasColumnName("katilim_tarihi");
            e.Property(g => g.Rol).HasColumnName("rol");
        });
    }
}