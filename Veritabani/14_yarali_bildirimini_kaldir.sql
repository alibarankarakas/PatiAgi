\encoding UTF8
\set ON_ERROR_STOP on
SET client_min_messages = warning;
SET ROLE patiagi_sahip;

DROP VIEW IF EXISTS vw_acik_bildirimler, vw_bildirim_maskeli, vw_ilce_ozeti;

CREATE VIEW vw_ilce_ozeti AS
SELECT i.ad AS ilce,
       (SELECT count(*) FROM besleme_noktalari n WHERE n.ilce_id = i.ilce_id) AS nokta_sayisi,
       (SELECT count(*) FROM besleme_noktalari n
         WHERE n.ilce_id = i.ilce_id AND fn_nokta_durumu(n.son_doldurma_tarihi) = 'Acil') AS acil_nokta,
       (SELECT count(*) FROM gonulluler g WHERE g.ilce_id = i.ilce_id) AS gonullu_sayisi
FROM ilceler i;
GRANT SELECT ON vw_ilce_ozeti TO patiagi_gonullu, patiagi_yonetici;

DROP PROCEDURE IF EXISTS sp_bildirim_durum_guncelle, sp_bildirim_ekle, sp_bildirim_sil;
DROP TABLE IF EXISTS bildirim_durum_gecmisi, yarali_bildirimleri, hayvan_turleri;
DROP FUNCTION IF EXISTS tf_durum_gecmisi_yaz();
