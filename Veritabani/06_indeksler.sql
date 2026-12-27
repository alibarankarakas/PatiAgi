-- 06: Sorgu performansı için indeksler
-- (PRIMARY KEY ve UNIQUE kısıtları kendi indekslerini zaten oluşturur.)
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

-- Bileşik indeks: bir noktanın geçmişi, en yeni kayıt önce
CREATE INDEX ix_kayitlar_nokta_tarih ON besleme_kayitlari (nokta_id, tarih DESC);
-- Tüm check-in listesi tarihe göre sıralanır
CREATE INDEX ix_kayitlar_tarih ON besleme_kayitlari (tarih DESC);
-- Gönüllü sıralaması kişiye göre sayar
CREATE INDEX ix_kayitlar_kisi ON besleme_kayitlari (kisi_id);

-- İfade indeksi: ad ile kişi arama (büyük/küçük harf duyarsız)
CREATE INDEX ix_kisiler_ad ON kisiler (lower(ad_soyad));

-- Kısmi indeks: yalnızca çözülmemiş bildirimler
CREATE INDEX ix_bildirimler_acik ON yarali_bildirimleri (ilce_id, bildirim_tarihi DESC) WHERE durum <> 'Cozuldu';

-- Yabancı anahtar indeksleri
CREATE INDEX ix_noktalar_ilce ON besleme_noktalari (ilce_id);
CREATE INDEX ix_gonulluler_ilce ON gonulluler (ilce_id);
CREATE INDEX ix_gecmis_bildirim ON bildirim_durum_gecmisi (bildirim_id);
