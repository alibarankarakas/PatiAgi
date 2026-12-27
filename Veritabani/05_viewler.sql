-- 05: View'ler
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

-- ---------- Sitenin okuduğu view'ler (telefon ve e-posta maskeli) ----------

CREATE VIEW vw_nokta_durumlari AS
SELECT n.nokta_id, n.ad, i.ad AS ilce, n.adres, n.tur, n.notlar,
       k.ad_soyad AS ekleyen, n.eklenme_tarihi, n.son_doldurma_tarihi,
       fn_nokta_durumu(n.son_doldurma_tarihi) AS durum
FROM besleme_noktalari n
JOIN ilceler i ON i.ilce_id = n.ilce_id
JOIN kisiler k ON k.kisi_id = n.ekleyen_kisi_id;

CREATE VIEW vw_besleme_gecmisi AS
SELECT b.kayit_id, b.nokta_id, n.ad AS nokta_adi, k.ad_soyad,
       b.mama_konuldu, b.su_konuldu, b.aciklama, b.tarih
FROM besleme_kayitlari b
JOIN besleme_noktalari n ON n.nokta_id = b.nokta_id
JOIN kisiler k ON k.kisi_id = b.kisi_id;

CREATE VIEW vw_gonullu_maskeli AS
SELECT g.gonullu_id, k.ad_soyad,
       fn_eposta_maskele(g.eposta) AS eposta,
       fn_telefon_maskele(g.telefon) AS telefon,
       i.ad AS ilce, g.uygun_zaman, g.araci_var, g.hakkinda, g.katilim_tarihi
FROM gonulluler g
JOIN kisiler k ON k.kisi_id = g.kisi_id
JOIN ilceler i ON i.ilce_id = g.ilce_id;

CREATE VIEW vw_bildirim_maskeli AS
SELECT b.bildirim_id, h.kod AS hayvan, b.ciddiyet, b.aciklama, i.ad AS ilce, b.konum_tarifi,
       k.ad_soyad AS bildiren,
       fn_telefon_maskele(b.iletisim_telefonu) AS telefon,
       b.durum, b.bildirim_tarihi
FROM yarali_bildirimleri b
JOIN hayvan_turleri h ON h.hayvan_turu_id = b.hayvan_turu_id
JOIN ilceler i ON i.ilce_id = b.ilce_id
JOIN kisiler k ON k.kisi_id = b.bildiren_kisi_id;

-- ---------- Rapor view'leri ----------

CREATE VIEW vw_acil_noktalar AS
SELECT nokta_id, ad, ilce, adres, son_doldurma_tarihi,
       round(EXTRACT(EPOCH FROM LOCALTIMESTAMP - son_doldurma_tarihi) / 3600) AS gecen_saat
FROM vw_nokta_durumlari
WHERE durum = 'Acil'
ORDER BY son_doldurma_tarihi NULLS FIRST;

CREATE VIEW vw_gonullu_siralamasi AS
SELECT rank() OVER (ORDER BY count(b.kayit_id) DESC) AS sira,
       k.ad_soyad, count(b.kayit_id) AS besleme_sayisi, max(b.tarih) AS son_besleme
FROM gonulluler g
JOIN kisiler k ON k.kisi_id = g.kisi_id
LEFT JOIN besleme_kayitlari b ON b.kisi_id = k.kisi_id
GROUP BY g.gonullu_id, k.ad_soyad;

CREATE VIEW vw_ilce_ozeti AS
SELECT i.ad AS ilce,
       (SELECT count(*) FROM besleme_noktalari n WHERE n.ilce_id = i.ilce_id) AS nokta_sayisi,
       (SELECT count(*) FROM besleme_noktalari n
         WHERE n.ilce_id = i.ilce_id AND fn_nokta_durumu(n.son_doldurma_tarihi) = 'Acil') AS acil_nokta,
       (SELECT count(*) FROM gonulluler g WHERE g.ilce_id = i.ilce_id) AS gonullu_sayisi,
       (SELECT count(*) FROM yarali_bildirimleri b
         WHERE b.ilce_id = i.ilce_id AND b.durum <> 'Cozuldu') AS acik_bildirim
FROM ilceler i;

-- Yalnızca yönetici görür: ekip bildiren kişiyi arayabilsin diye telefon açıktır
CREATE VIEW vw_acik_bildirimler AS
SELECT b.bildirim_id, h.ad AS hayvan, b.ciddiyet, i.ad AS ilce, b.konum_tarifi,
       k.ad_soyad AS bildiren, b.iletisim_telefonu, b.durum, b.bildirim_tarihi
FROM yarali_bildirimleri b
JOIN hayvan_turleri h ON h.hayvan_turu_id = b.hayvan_turu_id
JOIN ilceler i ON i.ilce_id = b.ilce_id
JOIN kisiler k ON k.kisi_id = b.bildiren_kisi_id
WHERE b.durum <> 'Cozuldu';
