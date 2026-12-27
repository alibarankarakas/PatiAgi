-- 11: Var olan bir üyeyi admin yapar ve giriş parolasını belirler. admin_ekle.ps1 çalıştırır.
-- Değerler Türkçe karakterler bozulmasın diye base64 olarak ortam değişkeninden gelir.
\set ON_ERROR_STOP on
\getenv eposta PATIAGI_ADMIN_EPOSTA
\getenv sifre PATIAGI_ADMIN_SIFRE
\getenv eski_eposta PATIAGI_ESKI_EPOSTA
SET ROLE patiagi_sahip;

-- İsteğe bağlı: üyenin kayıtlı e-postasını yeni yazılan adresle değiştirir
\if :{?eski_eposta}
    UPDATE gonulluler
    SET eposta = btrim(convert_from(decode(:'eposta', 'base64'), 'UTF8'))
    WHERE lower(eposta COLLATE "C") = lower(convert_from(decode(:'eski_eposta', 'base64'), 'UTF8') COLLATE "C");
\endif

WITH guncellenen AS (
    UPDATE gonulluler
    SET rol = 'Admin',
        sifre_ozeti = crypt(convert_from(decode(:'sifre', 'base64'), 'UTF8'), gen_salt('bf', 10))
    WHERE lower(eposta COLLATE "C") = lower(btrim(convert_from(decode(:'eposta', 'base64'), 'UTF8')) COLLATE "C")
    RETURNING 1)
SELECT count(*) = 1 AS bulundu FROM guncellenen \gset

\if :bulundu
\else
    DO $$ BEGIN RAISE EXCEPTION 'Bu e-posta ile kayıtlı üye yok. Önce sitede "Üye Ol" sayfasından kayıt ol.'; END $$;
\endif
