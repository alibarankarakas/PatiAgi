\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE FUNCTION fn_nokta_durumu(p_son_doldurma timestamp) RETURNS varchar
LANGUAGE sql STABLE AS $$
    SELECT CASE
        WHEN p_son_doldurma > LOCALTIMESTAMP - INTERVAL '12 hours' THEN 'Dolu'
        WHEN p_son_doldurma > LOCALTIMESTAMP - INTERVAL '24 hours' THEN 'Azaliyor'
        ELSE 'Acil'
    END;
$$;

CREATE FUNCTION fn_telefon_maskele(p_telefon varchar) RETURNS varchar
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN p_telefon IS NULL THEN NULL
        WHEN char_length(p_telefon) < 7 THEN repeat('*', char_length(p_telefon))
        ELSE left(p_telefon, 2) || repeat('*', char_length(p_telefon) - 4) || right(p_telefon, 2)
    END;
$$;

CREATE FUNCTION fn_eposta_maskele(p_eposta varchar) RETURNS varchar
LANGUAGE sql IMMUTABLE AS $$
    SELECT left(p_eposta, 1) || '***' || substring(p_eposta FROM position('@' IN p_eposta));
$$;

CREATE FUNCTION fn_eposta_kayitli_mi(p_eposta varchar) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM gonulluler
                   WHERE lower(eposta COLLATE "C") = lower(btrim(p_eposta) COLLATE "C"));
$$;

CREATE FUNCTION fn_kisi_bul_veya_ekle(p_ad_soyad varchar) RETURNS integer
LANGUAGE plpgsql AS $$
DECLARE
    v_ad varchar := btrim(p_ad_soyad);
    v_id integer;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext(lower(v_ad)));

    SELECT kisi_id INTO v_id FROM kisiler
    WHERE lower(ad_soyad) = lower(v_ad) ORDER BY kisi_id LIMIT 1;

    IF v_id IS NULL THEN
        INSERT INTO kisiler (ad_soyad) VALUES (v_ad) RETURNING kisi_id INTO v_id;
    END IF;
    RETURN v_id;
END;
$$;

CREATE FUNCTION fn_ilce_id(p_ad varchar) RETURNS integer
LANGUAGE plpgsql STABLE AS $$
DECLARE v_id integer;
BEGIN
    SELECT ilce_id INTO v_id FROM ilceler WHERE ad = p_ad;
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'İlçe bulunamadı: %', p_ad USING ERRCODE = 'foreign_key_violation';
    END IF;
    RETURN v_id;
END;
$$;

CREATE FUNCTION tf_son_doldurmayi_guncelle() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE besleme_noktalari
    SET son_doldurma_tarihi = GREATEST(son_doldurma_tarihi, NEW.tarih)
    WHERE nokta_id = NEW.nokta_id;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_kayit_sonrasi AFTER INSERT ON besleme_kayitlari
FOR EACH ROW EXECUTE FUNCTION tf_son_doldurmayi_guncelle();
