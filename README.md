# 🐾 Pati Ağı

Sokak hayvanları için mama ve su noktalarını gönüllülerle takip eden web sitesi ve veritabanı.
YZM 3107 Veritabanı Yönetim Sistemleri dersi projesi.

## Özellikler

- Besleme noktaları ve duruma göre renk: Dolu, Azalıyor, Acil
- Besleme kayıtları ve yaralı hayvan bildirimleri
- Üyelik, giriş, profil güncelleme ve parola sıfırlama
- Silme yetkisi yalnızca adminde
- Gönüllülerin telefon ve e-postaları sitede maskeli

## Teknolojiler

ASP.NET Core 8 MVC, Entity Framework Core (Npgsql), PostgreSQL 17

## Veritabanı

| Nesne | Adet | `Veritabani` klasöründeki dosya |
| --- | --- | --- |
| Tablo | 9 | 02, 12 |
| Kısıt (PK, FK, UNIQUE, CHECK) | 35 | 02, 10, 12 |
| Fonksiyon | 9 | 03, 10, 12 |
| Tetikleyici | 2 | 03 |
| Stored procedure | 12 | 04, 10, 12 |
| View | 8 | 05, 10 |
| İndeks | 8 | 06 |
| Rol ve yetki | 3 rol | 01, 07, 10, 12 |

Site tablolara doğrudan erişemez: view'lerden okur, prosedürlerle yazar. Parolalar bcrypt özeti olarak saklanır.

## Kurulum (Windows)

Gerekenler: .NET 8 SDK ve PostgreSQL 17.

```powershell
powershell -ExecutionPolicy Bypass -File .\Veritabani\kur.ps1
dotnet run --project PatiAgi
```

`kur.ps1`, PostgreSQL'in `postgres` parolasını sorar ve `patiagi` veritabanını kurar. Bağlantı bilgisi proje dosyalarına değil, `dotnet user-secrets` içine yazılır. Site http://localhost:5080 adresinde açılır.

Admin olmak için önce sitede üye ol, sonra:

```powershell
powershell -ExecutionPolicy Bypass -File .\Veritabani\admin_ekle.ps1
```

`09_ornek_veri_istege_bagli.sql` uydurma örnek kayıtlar ekler.
