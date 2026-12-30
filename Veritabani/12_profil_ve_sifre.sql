\encoding UTF8
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE TABLE IF NOT EXISTS sifre_sifirlama (
    gonullu_id   integer     NOT NULL,
    jeton_ozeti  bytea       NOT NULL,
    istek_tarihi timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT pk_sifre_sifirlama PRIMARY KEY (gonullu_id),
    CONSTRAINT uq_sifre_sifirlama_jeton UNIQUE (jeton_ozeti),
    CONSTRAINT fk_sifirlama_gonullu FOREIGN KEY (gonullu_id) REFERENCES gonulluler (gonullu_id) ON DELETE CASCADE
);

CREATE OR REPLACE FUNCTION fn_uye_iletisim(p_gonullu_id integer) RETURNS TABLE (eposta varchar, telefon varchar)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT g.eposta, g.telefon FROM gonulluler g WHERE g.gonullu_id = p_gonullu_id;
$$;

CREATE OR REPLACE FUNCTION fn_oturum_surumu(p_gonullu_id integer) RETURNS varchar
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT left(encode(digest(coalesce(sifre_ozeti, ''), 'sha256'), 'hex'), 16)
    FROM gonulluler WHERE gonullu_id = p_gonullu_id;
$$;

CREATE OR REPLACE PROCEDURE sp_gonullu_guncelle(
    p_gonullu_id integer, p_ad_soyad varchar, p_eposta varchar, p_telefon varchar, p_ilce varchar,
    p_uygun_zaman varchar, p_araci_var boolean, p_hakkinda varchar,
    p_mevcut_sifre varchar, p_yeni_sifre varchar,
    INOUT p_sonuc integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_uye gonulluler%ROWTYPE;
BEGIN
    SELECT * INTO v_uye FROM gonulluler WHERE gonullu_id = p_gonullu_id FOR UPDATE;
    IF NOT FOUND THEN p_sonuc := 0; RETURN; END IF;

    IF (p_yeni_sifre IS NOT NULL OR btrim(p_eposta) <> v_uye.eposta)
       AND (v_uye.sifre_ozeti = crypt(p_mevcut_sifre, v_uye.sifre_ozeti)) IS NOT TRUE THEN
        p_sonuc := -1; RETURN;
    END IF;

    BEGIN
        UPDATE gonulluler SET
            eposta = btrim(p_eposta),
            telefon = p_telefon,
            ilce_id = fn_ilce_id(p_ilce),
            uygun_zaman = p_uygun_zaman,
            araci_var = p_araci_var,
            hakkinda = p_hakkinda,
            sifre_ozeti = CASE WHEN p_yeni_sifre IS NULL THEN sifre_ozeti
                               ELSE crypt(p_yeni_sifre, gen_salt('bf', 10)) END
        WHERE gonullu_id = p_gonullu_id;
    EXCEPTION WHEN unique_violation THEN
        p_sonuc := -2; RETURN;
    END;

    UPDATE kisiler SET ad_soyad = btrim(p_ad_soyad) WHERE kisi_id = v_uye.kisi_id;

    IF p_yeni_sifre IS NOT NULL OR btrim(p_eposta) <> v_uye.eposta THEN
        DELETE FROM sifre_sifirlama WHERE gonullu_id = p_gonullu_id;
    END IF;
    p_sonuc := 1;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_sifirlama_baslat(p_eposta varchar, p_jeton varchar, INOUT p_sonuc integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO sifre_sifirlama AS s (gonullu_id, jeton_ozeti)
    SELECT gonullu_id, digest(p_jeton, 'sha256') FROM gonulluler
    WHERE lower(eposta COLLATE "C") = lower(btrim(p_eposta) COLLATE "C")
    ON CONFLICT (gonullu_id) DO UPDATE
        SET jeton_ozeti = EXCLUDED.jeton_ozeti, istek_tarihi = now()
        WHERE s.istek_tarihi < now() - INTERVAL '2 minutes';
    GET DIAGNOSTICS p_sonuc = ROW_COUNT;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_sifre_sifirla(p_jeton varchar, p_yeni_sifre varchar, INOUT p_sonuc integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id integer;
BEGIN
    DELETE FROM sifre_sifirlama
    WHERE jeton_ozeti = digest(p_jeton, 'sha256') AND istek_tarihi > now() - INTERVAL '30 minutes'
    RETURNING gonullu_id INTO v_id;

    UPDATE gonulluler SET sifre_ozeti = crypt(p_yeni_sifre, gen_salt('bf', 10)) WHERE gonullu_id = v_id;
    GET DIAGNOSTICS p_sonuc = ROW_COUNT;
END;
$$;

REVOKE ALL ON sifre_sifirlama FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_uye_iletisim, fn_oturum_surumu FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_gonullu_guncelle, sp_sifirlama_baslat, sp_sifre_sifirla FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_uye_iletisim, fn_oturum_surumu TO patiagi_uygulama;
GRANT EXECUTE ON PROCEDURE sp_gonullu_guncelle, sp_sifirlama_baslat, sp_sifre_sifirla TO patiagi_uygulama;
