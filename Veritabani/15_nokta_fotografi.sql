\encoding UTF8
\set ON_ERROR_STOP on
SET client_min_messages = warning;
SET ROLE patiagi_sahip;

CREATE TABLE IF NOT EXISTS nokta_fotograflari (
    nokta_id integer     NOT NULL,
    tur      varchar(10) NOT NULL,
    icerik   bytea       NOT NULL,
    CONSTRAINT pk_nokta_fotograflari PRIMARY KEY (nokta_id),
    CONSTRAINT fk_nokta_fotograflari_nokta FOREIGN KEY (nokta_id) REFERENCES besleme_noktalari (nokta_id) ON DELETE CASCADE,
    CONSTRAINT ck_nokta_fotograflari_tur CHECK (tur IN ('image/jpeg', 'image/png')),
    CONSTRAINT ck_nokta_fotograflari_boyut CHECK (octet_length(icerik) <= 5 * 1024 * 1024),
    CONSTRAINT ck_nokta_fotograflari_imza CHECK (
        substring(icerik FROM 1 FOR 3) = CASE tur WHEN 'image/jpeg' THEN '\xffd8ff'::bytea ELSE '\x89504e'::bytea END)
);

CREATE OR REPLACE VIEW vw_nokta_durumlari AS
SELECT n.nokta_id, n.ad, i.ad AS ilce, n.adres, n.tur, n.notlar,
       k.ad_soyad AS ekleyen, n.eklenme_tarihi, n.son_doldurma_tarihi,
       fn_nokta_durumu(n.son_doldurma_tarihi) AS durum,
       EXISTS (SELECT 1 FROM nokta_fotograflari f WHERE f.nokta_id = n.nokta_id) AS fotograf_var
FROM besleme_noktalari n
JOIN ilceler i ON i.ilce_id = n.ilce_id
JOIN kisiler k ON k.kisi_id = n.ekleyen_kisi_id;

CREATE OR REPLACE FUNCTION fn_nokta_fotografi(p_nokta_id integer) RETURNS TABLE (tur varchar, icerik bytea)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT f.tur, f.icerik FROM nokta_fotograflari f WHERE f.nokta_id = p_nokta_id;
$$;

DROP PROCEDURE IF EXISTS sp_nokta_ekle(varchar, varchar, varchar, varchar, varchar, integer, boolean, integer);
CREATE OR REPLACE PROCEDURE sp_nokta_ekle(
    p_ad varchar, p_ilce varchar, p_adres varchar, p_tur varchar, p_notlar varchar,
    p_gonullu_id integer, p_simdi_dolduruldu boolean,
    p_fotograf_turu varchar DEFAULT NULL, p_fotograf bytea DEFAULT NULL,
    INOUT p_nokta_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_noktalari (ad, ilce_id, adres, tur, notlar, ekleyen_kisi_id, son_doldurma_tarihi)
    VALUES (p_ad, fn_ilce_id(p_ilce), p_adres, p_tur, p_notlar,
            (SELECT kisi_id FROM gonulluler WHERE gonullu_id = p_gonullu_id),
            CASE WHEN p_simdi_dolduruldu THEN LOCALTIMESTAMP END)
    RETURNING nokta_id INTO p_nokta_id;

    IF p_fotograf IS NOT NULL THEN
        INSERT INTO nokta_fotograflari (nokta_id, tur, icerik)
        VALUES (p_nokta_id, p_fotograf_turu, p_fotograf);
    END IF;
END;
$$;

REVOKE ALL ON nokta_fotograflari FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_nokta_fotografi FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_nokta_ekle FROM PUBLIC;
GRANT SELECT ON nokta_fotograflari TO patiagi_yonetici;
GRANT EXECUTE ON FUNCTION fn_nokta_fotografi TO patiagi_uygulama;
GRANT EXECUTE ON PROCEDURE sp_nokta_ekle TO patiagi_uygulama;
