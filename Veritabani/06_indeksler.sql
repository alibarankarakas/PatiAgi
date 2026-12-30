\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE INDEX ix_kayitlar_nokta_tarih ON besleme_kayitlari (nokta_id, tarih DESC);
CREATE INDEX ix_kayitlar_tarih ON besleme_kayitlari (tarih DESC);
CREATE INDEX ix_kayitlar_kisi ON besleme_kayitlari (kisi_id);

CREATE INDEX ix_kisiler_ad ON kisiler (lower(ad_soyad));

CREATE INDEX ix_noktalar_ilce ON besleme_noktalari (ilce_id);
CREATE INDEX ix_gonulluler_ilce ON gonulluler (ilce_id);
