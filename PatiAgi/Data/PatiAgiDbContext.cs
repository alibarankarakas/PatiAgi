using Microsoft.EntityFrameworkCore;
using PatiAgi.Models;

namespace PatiAgi.Data;

public class PatiAgiDbContext : DbContext
{
    public PatiAgiDbContext(DbContextOptions<PatiAgiDbContext> options) : base(options) { }

    public DbSet<BeslemeNoktasi> BeslemeNoktalari => Set<BeslemeNoktasi>();
    public DbSet<BeslemeKaydi> BeslemeKayitlari => Set<BeslemeKaydi>();
    public DbSet<Gonullu> Gonulluler => Set<Gonullu>();

    protected override void ConfigureConventions(ModelConfigurationBuilder ayarlar) =>
        ayarlar.Properties<DateTime>().HaveColumnType("timestamp without time zone");

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<BeslemeNoktasi>(e =>
        {
            e.ToView("vw_nokta_durumlari");
            e.Ignore(n => n.SimdiDolduruldu);
            e.Ignore(n => n.Fotograf);
            e.Property(n => n.Id).HasColumnName("nokta_id");
            e.Property(n => n.Ad).HasColumnName("ad");
            e.Property(n => n.Ilce).HasColumnName("ilce");
            e.Property(n => n.Adres).HasColumnName("adres");
            e.Property(n => n.Tur).HasColumnName("tur").HasConversion<string>();
            e.Property(n => n.Notlar).HasColumnName("notlar");
            e.Property(n => n.EkleyenGonullu).HasColumnName("ekleyen");
            e.Property(n => n.EklenmeTarihi).HasColumnName("eklenme_tarihi");
            e.Property(n => n.SonDoldurmaTarihi).HasColumnName("son_doldurma_tarihi");
            e.Property(n => n.FotografVar).HasColumnName("fotograf_var");
        });

        modelBuilder.Entity<BeslemeKaydi>(e =>
        {
            e.ToView("vw_besleme_gecmisi");
            e.Ignore(k => k.Fotograf);
            e.Property(k => k.Id).HasColumnName("kayit_id");
            e.Property(k => k.BeslemeNoktasiId).HasColumnName("nokta_id");
            e.Property(k => k.BeslemeNoktasiAdi).HasColumnName("nokta_adi");
            e.Property(k => k.GonulluAdi).HasColumnName("ad_soyad");
            e.Property(k => k.MamaKonuldu).HasColumnName("mama_konuldu");
            e.Property(k => k.SuKonuldu).HasColumnName("su_konuldu");
            e.Property(k => k.Not).HasColumnName("aciklama");
            e.Property(k => k.Tarih).HasColumnName("tarih");
            e.Property(k => k.FotografVar).HasColumnName("fotograf_var");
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