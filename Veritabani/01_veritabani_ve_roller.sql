-- 01: Roller ve veritabanı. "postgres" kullanıcısı ile, postgres veritabanına bağlıyken çalışır.
-- Web kullanıcısının parolası dosyada yazmaz; kur.ps1 onu PATIAGI_WEB_SIFRE ortam değişkeniyle verir.
\set ON_ERROR_STOP on
\getenv web_sifre PATIAGI_WEB_SIFRE

-- Nesnelerin sahibi. Kimse bu rolle giriş yapamaz.
CREATE ROLE patiagi_sahip    NOLOGIN;

-- Yetki grupları
CREATE ROLE patiagi_yonetici NOLOGIN;
CREATE ROLE patiagi_gonullu  NOLOGIN;
CREATE ROLE patiagi_uygulama NOLOGIN IN ROLE patiagi_gonullu; -- gönüllünün okuma yetkilerini devralır

-- Web sitesinin bağlandığı kullanıcı; yalnızca uygulama grubunun yetkilerini alır.
CREATE ROLE patiagi_web LOGIN PASSWORD :'web_sifre' CONNECTION LIMIT 50 IN ROLE patiagi_uygulama;

-- Türkçe sıralama ve küçük harf dönüşümü (I/ı, İ/i) için ICU tr-TR kullanılır.
CREATE DATABASE patiagi
    OWNER patiagi_sahip
    TEMPLATE template0
    ENCODING 'UTF8'
    LOCALE_PROVIDER icu
    ICU_LOCALE 'tr-TR';

REVOKE ALL ON DATABASE patiagi FROM PUBLIC;
GRANT CONNECT ON DATABASE patiagi TO patiagi_yonetici, patiagi_gonullu, patiagi_uygulama;
