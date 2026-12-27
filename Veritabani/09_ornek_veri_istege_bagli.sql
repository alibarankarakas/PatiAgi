-- 09: UYDURMA örnek veri. kur.ps1 bunu ÇALIŞTIRMAZ; sunumda view'leri dolu göstermek istersen elle çalıştır.
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;
BEGIN;

-- Örnek üyelerin parolası yoktur, bu hesaplarla giriş yapılamaz.

CALL sp_gonullu_ekle('Örnek Gönüllü A', 'ornek.a@example.com', '05550000001', 'Turgutlu',  'Sabah', true,  NULL, NULL) \gset A_
CALL sp_gonullu_ekle('Örnek Gönüllü B', 'ornek.b@example.com', '05550000002', 'Salihli',   'Aksam', false, NULL, NULL) \gset B_
CALL sp_gonullu_ekle('Örnek Gönüllü C', 'ornek.c@example.com', NULL,          'Yunusemre', 'Ogle',  false, NULL, NULL) \gset C_

CALL sp_nokta_ekle('Örnek Park',      'Turgutlu',   'Parkın girişi',      'MamaVeSu', NULL, :A_p_gonullu_id, false);
CALL sp_nokta_ekle('Örnek Meydan',    'Salihli',    'Çeşmenin yanı',      'Su',       NULL, :B_p_gonullu_id, false);
CALL sp_nokta_ekle('Örnek Kampüs',    'Turgutlu',   'Kütüphanenin arkası','Mama',     NULL, :A_p_gonullu_id, false);
CALL sp_nokta_ekle('Örnek İstasyon',  'Yunusemre',  'Durağın yanı',       'MamaVeSu', NULL, :C_p_gonullu_id, false);

INSERT INTO besleme_kayitlari (nokta_id, kisi_id, mama_konuldu, su_konuldu, aciklama, tarih)
SELECT n.nokta_id, k.kisi_id, v.mama, v.su, v.aciklama, LOCALTIMESTAMP - v.once
FROM (VALUES
    ('Örnek Park',     'Örnek Gönüllü A', true,  true,  '4 kedi vardı', INTERVAL '3 hours'),
    ('Örnek Park',     'Örnek Gönüllü B', true,  false, NULL,           INTERVAL '30 hours'),
    ('Örnek Meydan',   'Örnek Gönüllü B', false, true,  NULL,           INTERVAL '16 hours'),
    ('Örnek Kampüs',   'Örnek Gönüllü A', true,  false, NULL,           INTERVAL '50 hours')
) AS v(nokta, kisi, mama, su, aciklama, once)
JOIN besleme_noktalari n ON n.ad = v.nokta
JOIN kisiler k ON k.ad_soyad = v.kisi;

CALL sp_bildirim_ekle('Kedi', 'Orta', 'Ön patisinin üzerine basamıyor.', 'Salihli', 'Örnek Meydan yakını', 'Örnek Gönüllü B', '05550000002');

COMMIT;
