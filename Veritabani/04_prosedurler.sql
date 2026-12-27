-- 04: Stored procedure'ler. Site tablolara doğrudan yazamaz, bütün yazma işlemleri buradan geçer.
-- SECURITY DEFINER: çağıranın değil, nesne sahibinin yetkisiyle çalışır.
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

-- Besle / check-in
CREATE PROCEDURE sp_besleme_kaydi_ekle(
    p_nokta_id integer, p_ad_soyad varchar, p_mama boolean, p_su boolean, p_aciklama varchar,
    INOUT p_kayit_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_kayitlari (nokta_id, kisi_id, mama_konuldu, su_konuldu, aciklama)
    VALUES (p_nokta_id, fn_kisi_bul_veya_ekle(p_ad_soyad), p_mama, p_su, p_aciklama)
    RETURNING kayit_id INTO p_kayit_id;
    -- son_doldurma_tarihi alanını tg_kayit_sonrasi tetikleyicisi günceller
END;
$$;

-- Durum yalnızca ileri gider: Yeni -> EkipYolda -> TedaviEdiliyor -> Cozuldu
CREATE PROCEDURE sp_bildirim_durum_guncelle(p_bildirim_id integer, p_yeni_durum varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    c_sira constant varchar[] := ARRAY['Yeni', 'EkipYolda', 'TedaviEdiliyor', 'Cozuldu'];
    v_eski varchar;
BEGIN
    SELECT durum INTO v_eski FROM yarali_bildirimleri WHERE bildirim_id = p_bildirim_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Bildirim bulunamadı: %', p_bildirim_id;
    END IF;
    IF array_position(c_sira, p_yeni_durum) IS NULL THEN
        RAISE EXCEPTION 'Geçersiz durum: %', p_yeni_durum;
    END IF;
    IF array_position(c_sira, p_yeni_durum) <= array_position(c_sira, v_eski) THEN
        RAISE EXCEPTION 'Durum geriye alınamaz: % -> %', v_eski, p_yeni_durum;
    END IF;

    UPDATE yarali_bildirimleri SET durum = p_yeni_durum WHERE bildirim_id = p_bildirim_id;
END;
$$;

CREATE PROCEDURE sp_bildirim_ekle(
    p_hayvan_kodu varchar, p_ciddiyet varchar, p_aciklama varchar, p_ilce varchar,
    p_konum_tarifi varchar, p_bildiren varchar, p_telefon varchar,
    INOUT p_bildirim_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO yarali_bildirimleri
        (hayvan_turu_id, ciddiyet, aciklama, ilce_id, konum_tarifi, bildiren_kisi_id, iletisim_telefonu)
    VALUES
        ((SELECT hayvan_turu_id FROM hayvan_turleri WHERE kod = p_hayvan_kodu),
         p_ciddiyet, p_aciklama, fn_ilce_id(p_ilce), p_konum_tarifi,
         fn_kisi_bul_veya_ekle(p_bildiren), p_telefon)
    RETURNING bildirim_id INTO p_bildirim_id;
END;
$$;

CREATE PROCEDURE sp_bildirim_sil(p_bildirim_id integer, INOUT p_silinen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    DELETE FROM yarali_bildirimleri WHERE bildirim_id = p_bildirim_id;
    GET DIAGNOSTICS p_silinen = ROW_COUNT;
END;
$$;

CREATE PROCEDURE sp_nokta_ekle(
    p_ad varchar, p_ilce varchar, p_adres varchar, p_tur varchar, p_notlar varchar,
    p_ekleyen varchar, p_simdi_dolduruldu boolean,
    INOUT p_nokta_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_noktalari (ad, ilce_id, adres, tur, notlar, ekleyen_kisi_id, son_doldurma_tarihi)
    VALUES (p_ad, fn_ilce_id(p_ilce), p_adres, p_tur, p_notlar, fn_kisi_bul_veya_ekle(p_ekleyen),
            CASE WHEN p_simdi_dolduruldu THEN LOCALTIMESTAMP END)
    RETURNING nokta_id INTO p_nokta_id;
END;
$$;

CREATE PROCEDURE sp_nokta_guncelle(
    p_nokta_id integer, p_ad varchar, p_ilce varchar, p_adres varchar, p_tur varchar, p_notlar varchar,
    p_ekleyen varchar, p_simdi_dolduruldu boolean,
    INOUT p_guncellenen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE besleme_noktalari SET
        ad = p_ad,
        ilce_id = fn_ilce_id(p_ilce),
        adres = p_adres,
        tur = p_tur,
        notlar = p_notlar,
        ekleyen_kisi_id = fn_kisi_bul_veya_ekle(p_ekleyen),
        son_doldurma_tarihi = CASE WHEN p_simdi_dolduruldu THEN LOCALTIMESTAMP ELSE son_doldurma_tarihi END
    WHERE nokta_id = p_nokta_id;
    GET DIAGNOSTICS p_guncellenen = ROW_COUNT;
END;
$$;

-- Noktanın besleme kayıtları da ON DELETE CASCADE ile silinir
CREATE PROCEDURE sp_nokta_sil(p_nokta_id integer, INOUT p_silinen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    DELETE FROM besleme_noktalari WHERE nokta_id = p_nokta_id;
    GET DIAGNOSTICS p_silinen = ROW_COUNT;
END;
$$;

CREATE PROCEDURE sp_gonullu_ekle(
    p_ad_soyad varchar, p_eposta varchar, p_telefon varchar, p_ilce varchar,
    p_uygun_zaman varchar, p_araci_var boolean, p_hakkinda varchar,
    INOUT p_gonullu_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_kisi_id integer := fn_kisi_bul_veya_ekle(p_ad_soyad);
BEGIN
    -- Aynı adı taşıyan başka bir gönüllü varsa bu yeni bir kişidir
    IF EXISTS (SELECT 1 FROM gonulluler WHERE kisi_id = v_kisi_id) THEN
        INSERT INTO kisiler (ad_soyad) VALUES (btrim(p_ad_soyad)) RETURNING kisi_id INTO v_kisi_id;
    END IF;

    INSERT INTO gonulluler (kisi_id, ilce_id, eposta, telefon, uygun_zaman, araci_var, hakkinda)
    VALUES (v_kisi_id, fn_ilce_id(p_ilce), btrim(p_eposta), p_telefon, p_uygun_zaman, p_araci_var, p_hakkinda)
    RETURNING gonullu_id INTO p_gonullu_id;
END;
$$;

-- Kişi kaydı kalır, böylece besleme geçmişi bozulmaz
CREATE PROCEDURE sp_gonullu_sil(p_gonullu_id integer, INOUT p_silinen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    DELETE FROM gonulluler WHERE gonullu_id = p_gonullu_id;
    GET DIAGNOSTICS p_silinen = ROW_COUNT;
END;
$$;
