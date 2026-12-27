-- 07: Yetkilendirme. Varsayılan olarak herkese kapalı, sonra her role yalnızca gereken kadarı açılır.
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

REVOKE ALL ON ALL TABLES     IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL ROUTINES   IN SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO patiagi_yonetici, patiagi_gonullu, patiagi_uygulama;

-- Gönüllü: yalnızca okur, kişisel bilgileri maskeli görür
GRANT SELECT ON vw_nokta_durumlari, vw_acil_noktalar, vw_besleme_gecmisi,
                vw_gonullu_siralamasi, vw_ilce_ozeti,
                vw_gonullu_maskeli, vw_bildirim_maskeli
    TO patiagi_gonullu;

-- Uygulama (web sitesi): view'lerden okur, prosedürlerle yazar. Tablolara doğrudan erişemez.
-- (Okuma yetkileri patiagi_gonullu rolünden gelir, bkz. 01.)
GRANT SELECT ON ilceler TO patiagi_uygulama;
GRANT EXECUTE ON FUNCTION fn_eposta_kayitli_mi TO patiagi_uygulama;
GRANT EXECUTE ON PROCEDURE
    sp_nokta_ekle, sp_nokta_guncelle, sp_nokta_sil,
    sp_besleme_kaydi_ekle,
    sp_bildirim_ekle, sp_bildirim_sil,
    sp_gonullu_ekle, sp_gonullu_sil
    TO patiagi_uygulama;

-- Yönetici: tabloları maskesiz okur, bildirim durumunu değiştirir
GRANT SELECT ON ALL TABLES IN SCHEMA public TO patiagi_yonetici;
GRANT EXECUTE ON PROCEDURE sp_bildirim_durum_guncelle TO patiagi_yonetici;

-- View'lerin içindeki fonksiyonları view'i okuyan rol çalıştırır
GRANT EXECUTE ON FUNCTION fn_nokta_durumu, fn_telefon_maskele, fn_eposta_maskele
    TO patiagi_gonullu, patiagi_yonetici;
