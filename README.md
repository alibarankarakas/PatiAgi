# 🐾 Pati Ağı

Sokak hayvanları için mama ve su noktalarını gönüllülerle takip eden web sitesi ve veritabanı.
YZM 3107 Veritabanı Yönetim Sistemleri dersi projesi.

## Özellikler

- Besleme noktaları ve duruma göre renk: Dolu, Azalıyor, Acil
- Besleme noktalarına ve kayıtlarına isteğe bağlı fotoğraf (JPG/PNG, en fazla 5 MB; konum bilgisi silinir)
- Üyelik, giriş, profil güncelleme ve parola sıfırlama
- Silme yetkisi yalnızca adminde
- Gönüllülerin telefon ve e-postaları sitede maskeli

## Teknolojiler

ASP.NET Core 8 MVC, Entity Framework Core (Npgsql), PostgreSQL 17

## Veritabanı

| Nesne | Adet | `Veritabani` klasöründeki dosya |
| --- | --- | --- |
| Tablo | 8 | 02, 12, 13, 15 |
| Kısıt (PK, FK, UNIQUE, CHECK) | 33 | 02, 10, 12, 13, 15 |
| Fonksiyon | 11 | 03, 10, 12, 13, 15 |
| Tetikleyici | 1 | 03 |
| Stored procedure | 10 | 04, 10, 12, 13, 15 |
| View | 6 | 05, 10, 13, 15 |
| İndeks | 6 | 06 |
| Rol ve yetki | 3 rol | 01, 07, 10, 12, 13, 15 |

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

Eski sürümü kurmuş olanlar `kur.ps1` yerine `guncelle.ps1` çalıştırır; önce yedek alır, sonra yaralı bildirimi tablolarını kaldırıp fotoğraf desteğini ekler.

`09_ornek_veri_istege_bagli.sql` uydurma örnek kayıtlar ekler.
