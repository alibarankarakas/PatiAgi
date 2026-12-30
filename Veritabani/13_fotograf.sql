\encoding UTF8
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE TABLE IF NOT EXISTS besleme_fotograflari (
    kayit_id integer     NOT NULL,
    tur      varchar(10) NOT NULL,
    icerik   bytea       NOT NULL,
    CONSTRAINT pk_besleme_fotograflari PRIMARY KEY (kayit_id),
    CONSTRAINT fk_fotograflar_kayit FOREIGN KEY (kayit_id) REFERENCES besleme_kayitlari (kayit_id) ON DELETE CASCADE,
    CONSTRAINT ck_fotograflar_tur CHECK (tur IN ('image/jpeg', 'image/png')),
    CONSTRAINT ck_fotograflar_boyut CHECK (octet_length(icerik) <= 5 * 1024 * 1024),
    CONSTRAINT ck_fotograflar_imza CHECK (
        substring(icerik FROM 1 FOR 3) = CASE tur WHEN 'image/jpeg' THEN '\xffd8ff'::bytea ELSE '\x89504e'::bytea END)
);

CREATE OR REPLACE VIEW vw_besleme_gecmisi AS
SELECT b.kayit_id, b.nokta_id, n.ad AS nokta_adi, k.ad_soyad,
       b.mama_konuldu, b.su_konuldu, b.aciklama, b.tarih,
       EXISTS (SELECT 1 FROM besleme_fotograflari f WHERE f.kayit_id = b.kayit_id) AS fotograf_var
FROM besleme_kayitlari b
JOIN besleme_noktalari n ON n.nokta_id = b.nokta_id
JOIN kisiler k ON k.kisi_id = b.kisi_id;

CREATE OR REPLACE FUNCTION fn_kayit_fotografi(p_kayit_id integer) RETURNS TABLE (tur varchar, icerik bytea)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT f.tur, f.icerik FROM besleme_fotograflari f WHERE f.kayit_id = p_kayit_id;
$$;

DROP PROCEDURE IF EXISTS sp_besleme_kaydi_ekle(integer, integer, boolean, boolean, varchar, integer);
CREATE OR REPLACE PROCEDURE sp_besleme_kaydi_ekle(
    p_nokta_id integer, p_gonullu_id integer, p_mama boolean, p_su boolean, p_aciklama varchar,
    p_fotograf_turu varchar, p_fotograf bytea,
    INOUT p_kayit_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_kayitlari (nokta_id, kisi_id, mama_konuldu, su_konuldu, aciklama)
    VALUES (p_nokta_id, (SELECT kisi_id FROM gonulluler WHERE gonullu_id = p_gonullu_id), p_mama, p_su, p_aciklama)
    RETURNING kayit_id INTO p_kayit_id;

    IF p_fotograf IS NOT NULL THEN
        INSERT INTO besleme_fotograflari (kayit_id, tur, icerik)
        VALUES (p_kayit_id, p_fotograf_turu, p_fotograf);
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_fotograf_sil(p_kayit_id integer, INOUT p_silinen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    DELETE FROM besleme_fotograflari WHERE kayit_id = p_kayit_id;
    GET DIAGNOSTICS p_silinen = ROW_COUNT;
END;
$$;

REVOKE ALL ON besleme_fotograflari FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_kayit_fotografi FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_besleme_kaydi_ekle, sp_fotograf_sil FROM PUBLIC;
GRANT SELECT ON besleme_fotograflari TO patiagi_yonetici;
GRANT EXECUTE ON FUNCTION fn_kayit_fotografi TO patiagi_uygulama;
GRANT EXECUTE ON PROCEDURE sp_besleme_kaydi_ekle, sp_fotograf_sil TO patiagi_uygulama;
