-- 03: Kullanıcı tanımlı fonksiyonlar ve tetikleyiciler
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

-- Son doldurmadan beri geçen süreye göre durum: 12 saatten az Dolu, 24 saatten az Azaliyor, sonrası Acil
CREATE FUNCTION fn_nokta_durumu(p_son_doldurma timestamp) RETURNS varchar
LANGUAGE sql STABLE AS $$
    SELECT CASE
        WHEN p_son_doldurma > LOCALTIMESTAMP - INTERVAL '12 hours' THEN 'Dolu'
        WHEN p_son_doldurma > LOCALTIMESTAMP - INTERVAL '24 hours' THEN 'Azaliyor'
        ELSE 'Acil'
    END;
$$;

-- 05321234567 -> 05*******67
CREATE FUNCTION fn_telefon_maskele(p_telefon varchar) RETURNS varchar
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN p_telefon IS NULL THEN NULL
        WHEN char_length(p_telefon) < 7 THEN repeat('*', char_length(p_telefon))
        ELSE left(p_telefon, 2) || repeat('*', char_length(p_telefon) - 4) || right(p_telefon, 2)
    END;
$$;

-- ornek@posta.com -> o***@posta.com
CREATE FUNCTION fn_eposta_maskele(p_eposta varchar) RETURNS varchar
LANGUAGE sql IMMUTABLE AS $$
    SELECT left(p_eposta, 1) || '***' || substring(p_eposta FROM position('@' IN p_eposta));
$$;

-- Site kayıtlı e-postayı göremez, yalnızca "bu e-posta var mı?" diye sorabilir.
CREATE FUNCTION fn_eposta_kayitli_mi(p_eposta varchar) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM gonulluler
                   WHERE lower(eposta COLLATE "C") = lower(btrim(p_eposta) COLLATE "C"));
$$;

-- Adı verilen kişiyi bulur, yoksa ekler. Yalnızca prosedürlerin içinden çağrılır.
CREATE FUNCTION fn_kisi_bul_veya_ekle(p_ad_soyad varchar) RETURNS integer
LANGUAGE plpgsql AS $$
DECLARE
    v_ad varchar := btrim(p_ad_soyad);
    v_id integer;
BEGIN
    -- Aynı ad aynı anda iki kez eklenmesin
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

-- Tetikleyici 1: besleme kaydı girilince noktanın son doldurma tarihi güncellenir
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

-- Tetikleyici 2: bildirim açılınca ve durumu değişince geçmişe yazılır
CREATE FUNCTION tf_durum_gecmisi_yaz() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO bildirim_durum_gecmisi (bildirim_id, eski_durum, yeni_durum)
        VALUES (NEW.bildirim_id, NULL, NEW.durum);
    ELSIF OLD.durum IS DISTINCT FROM NEW.durum THEN
        INSERT INTO bildirim_durum_gecmisi (bildirim_id, eski_durum, yeni_durum)
        VALUES (NEW.bildirim_id, OLD.durum, NEW.durum);
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_bildirim_durumu AFTER INSERT OR UPDATE OF durum ON yarali_bildirimleri
FOR EACH ROW EXECUTE FUNCTION tf_durum_gecmisi_yaz();
