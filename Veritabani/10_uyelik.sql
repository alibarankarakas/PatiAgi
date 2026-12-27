-- 10: Üyelik, giriş ve admin rolü. 01-07'den sonra bir kez çalışır (kur.ps1 ya da admin_ekle.ps1 çalıştırır).
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Parolanın kendisi değil, tuzlanmış bcrypt özeti saklanır. Özeti boş olan üye giriş yapamaz.
ALTER TABLE gonulluler
    ADD COLUMN rol varchar(10) NOT NULL DEFAULT 'Uye',
    ADD COLUMN sifre_ozeti varchar(60),
    ADD CONSTRAINT ck_gonulluler_rol CHECK (rol IN ('Uye', 'Admin'));

CREATE OR REPLACE VIEW vw_gonullu_maskeli AS
SELECT g.gonullu_id, k.ad_soyad,
       fn_eposta_maskele(g.eposta) AS eposta,
       fn_telefon_maskele(g.telefon) AS telefon,
       i.ad AS ilce, g.uygun_zaman, g.araci_var, g.hakkinda, g.katilim_tarihi,
       g.rol
FROM gonulluler g
JOIN kisiler k ON k.kisi_id = g.kisi_id
JOIN ilceler i ON i.ilce_id = g.ilce_id;

-- E-posta ve parola doğruysa üyenin numarasını, değilse NULL döndürür. Site parola özetini hiç görmez.
CREATE FUNCTION fn_giris(p_eposta varchar, p_sifre varchar) RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT gonullu_id FROM gonulluler
    WHERE lower(eposta COLLATE "C") = lower(btrim(p_eposta) COLLATE "C")
      AND sifre_ozeti = crypt(p_sifre, sifre_ozeti);
$$;

-- Aşağıdaki prosedürler artık elle yazılan adı değil, giriş yapan üyenin numarasını alır.
DROP PROCEDURE sp_gonullu_ekle(varchar, varchar, varchar, varchar, varchar, boolean, varchar, integer);
DROP PROCEDURE sp_besleme_kaydi_ekle(integer, varchar, boolean, boolean, varchar, integer);
DROP PROCEDURE sp_nokta_ekle(varchar, varchar, varchar, varchar, varchar, varchar, boolean, integer);
DROP PROCEDURE sp_nokta_guncelle(integer, varchar, varchar, varchar, varchar, varchar, varchar, boolean, integer);

CREATE PROCEDURE sp_gonullu_ekle(
    p_ad_soyad varchar, p_eposta varchar, p_telefon varchar, p_ilce varchar,
    p_uygun_zaman varchar, p_araci_var boolean, p_hakkinda varchar, p_sifre varchar,
    INOUT p_gonullu_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_kisi_id integer := fn_kisi_bul_veya_ekle(p_ad_soyad);
BEGIN
    -- Aynı adı taşıyan başka bir gönüllü varsa bu yeni bir kişidir
    IF EXISTS (SELECT 1 FROM gonulluler WHERE kisi_id = v_kisi_id) THEN
        INSERT INTO kisiler (ad_soyad) VALUES (btrim(p_ad_soyad)) RETURNING kisi_id INTO v_kisi_id;
    END IF;

    INSERT INTO gonulluler (kisi_id, ilce_id, eposta, telefon, uygun_zaman, araci_var, hakkinda, sifre_ozeti)
    VALUES (v_kisi_id, fn_ilce_id(p_ilce), btrim(p_eposta), p_telefon, p_uygun_zaman, p_araci_var, p_hakkinda,
            crypt(p_sifre, gen_salt('bf', 10)))
    RETURNING gonullu_id INTO p_gonullu_id;
END;
$$;

CREATE PROCEDURE sp_besleme_kaydi_ekle(
    p_nokta_id integer, p_gonullu_id integer, p_mama boolean, p_su boolean, p_aciklama varchar,
    INOUT p_kayit_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_kayitlari (nokta_id, kisi_id, mama_konuldu, su_konuldu, aciklama)
    VALUES (p_nokta_id, (SELECT kisi_id FROM gonulluler WHERE gonullu_id = p_gonullu_id), p_mama, p_su, p_aciklama)
    RETURNING kayit_id INTO p_kayit_id;
    -- son_doldurma_tarihi alanını tg_kayit_sonrasi tetikleyicisi günceller
END;
$$;

CREATE PROCEDURE sp_nokta_ekle(
    p_ad varchar, p_ilce varchar, p_adres varchar, p_tur varchar, p_notlar varchar,
    p_gonullu_id integer, p_simdi_dolduruldu boolean,
    INOUT p_nokta_id integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO besleme_noktalari (ad, ilce_id, adres, tur, notlar, ekleyen_kisi_id, son_doldurma_tarihi)
    VALUES (p_ad, fn_ilce_id(p_ilce), p_adres, p_tur, p_notlar,
            (SELECT kisi_id FROM gonulluler WHERE gonullu_id = p_gonullu_id),
            CASE WHEN p_simdi_dolduruldu THEN LOCALTIMESTAMP END)
    RETURNING nokta_id INTO p_nokta_id;
END;
$$;

-- Noktayı ilk ekleyen kişi düzenlemeyle değişmez
CREATE PROCEDURE sp_nokta_guncelle(
    p_nokta_id integer, p_ad varchar, p_ilce varchar, p_adres varchar, p_tur varchar, p_notlar varchar,
    p_simdi_dolduruldu boolean,
    INOUT p_guncellenen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE besleme_noktalari SET
        ad = p_ad,
        ilce_id = fn_ilce_id(p_ilce),
        adres = p_adres,
        tur = p_tur,
        notlar = p_notlar,
        son_doldurma_tarihi = CASE WHEN p_simdi_dolduruldu THEN LOCALTIMESTAMP ELSE son_doldurma_tarihi END
    WHERE nokta_id = p_nokta_id;
    GET DIAGNOSTICS p_guncellenen = ROW_COUNT;
END;
$$;

-- Admin hesabı silinemez; böylece site yöneticisiz kalmaz
CREATE OR REPLACE PROCEDURE sp_gonullu_sil(p_gonullu_id integer, INOUT p_silinen integer DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    DELETE FROM gonulluler WHERE gonullu_id = p_gonullu_id AND rol <> 'Admin';
    GET DIAGNOSTICS p_silinen = ROW_COUNT;
END;
$$;

REVOKE ALL ON FUNCTION fn_giris FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_gonullu_ekle, sp_besleme_kaydi_ekle, sp_nokta_ekle, sp_nokta_guncelle FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_giris TO patiagi_uygulama;
GRANT EXECUTE ON PROCEDURE sp_gonullu_ekle, sp_besleme_kaydi_ekle, sp_nokta_ekle, sp_nokta_guncelle TO patiagi_uygulama;
