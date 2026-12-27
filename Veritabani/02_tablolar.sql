-- 02: Tablolar ve kısıtlar (8 varlık, 3. normal form)
\set ON_ERROR_STOP on
SET ROLE patiagi_sahip;

CREATE TABLE ilceler (
    ilce_id  integer GENERATED ALWAYS AS IDENTITY,
    ad       varchar(40) NOT NULL,
    CONSTRAINT pk_ilceler PRIMARY KEY (ilce_id),
    CONSTRAINT uq_ilceler_ad UNIQUE (ad)
);

CREATE TABLE hayvan_turleri (
    hayvan_turu_id integer GENERATED ALWAYS AS IDENTITY,
    kod            varchar(20) NOT NULL,
    ad             varchar(20) NOT NULL,
    CONSTRAINT pk_hayvan_turleri PRIMARY KEY (hayvan_turu_id),
    CONSTRAINT uq_hayvan_turleri_kod UNIQUE (kod)
);

-- Sitede adı geçen herkes: nokta ekleyen, kap dolduran, bildirim yapan.
CREATE TABLE kisiler (
    kisi_id   integer GENERATED ALWAYS AS IDENTITY,
    ad_soyad  varchar(50) NOT NULL,
    CONSTRAINT pk_kisiler PRIMARY KEY (kisi_id),
    CONSTRAINT ck_kisiler_ad_soyad CHECK (ad_soyad = btrim(ad_soyad) AND ad_soyad <> '')
);

-- Bir kişi en fazla bir kez gönüllü olabilir (1-1 ilişki).
CREATE TABLE gonulluler (
    gonullu_id     integer GENERATED ALWAYS AS IDENTITY,
    kisi_id        integer      NOT NULL,
    ilce_id        integer      NOT NULL,
    eposta         varchar(254) NOT NULL,
    telefon        varchar(25),
    uygun_zaman    varchar(10)  NOT NULL,
    araci_var      boolean      NOT NULL DEFAULT false,
    hakkinda       varchar(250),
    katilim_tarihi timestamp    NOT NULL DEFAULT LOCALTIMESTAMP,
    CONSTRAINT pk_gonulluler PRIMARY KEY (gonullu_id),
    CONSTRAINT uq_gonulluler_kisi UNIQUE (kisi_id),
    CONSTRAINT fk_gonulluler_kisi FOREIGN KEY (kisi_id) REFERENCES kisiler (kisi_id) ON DELETE RESTRICT,
    CONSTRAINT fk_gonulluler_ilce FOREIGN KEY (ilce_id) REFERENCES ilceler (ilce_id) ON DELETE RESTRICT,
    CONSTRAINT ck_gonulluler_eposta CHECK (eposta LIKE '_%@_%'),
    CONSTRAINT ck_gonulluler_zaman CHECK (uygun_zaman IN ('Sabah', 'Ogle', 'Aksam'))
);
-- Aynı e-posta büyük/küçük harf farkıyla ikinci kez kaydedilemez.
CREATE UNIQUE INDEX uq_gonulluler_eposta ON gonulluler (lower(eposta COLLATE "C"));

CREATE TABLE besleme_noktalari (
    nokta_id            integer GENERATED ALWAYS AS IDENTITY,
    ad                  varchar(60)  NOT NULL,
    ilce_id             integer      NOT NULL,
    adres               varchar(150) NOT NULL,
    tur                 varchar(10)  NOT NULL DEFAULT 'MamaVeSu',
    notlar              varchar(300),
    ekleyen_kisi_id     integer      NOT NULL,
    eklenme_tarihi      timestamp    NOT NULL DEFAULT LOCALTIMESTAMP,
    -- Her listelemede geçmişi taramamak için burada da tutulur; tetikleyici günceller.
    son_doldurma_tarihi timestamp,
    CONSTRAINT pk_besleme_noktalari PRIMARY KEY (nokta_id),
    CONSTRAINT fk_noktalar_ilce FOREIGN KEY (ilce_id) REFERENCES ilceler (ilce_id) ON DELETE RESTRICT,
    CONSTRAINT fk_noktalar_kisi FOREIGN KEY (ekleyen_kisi_id) REFERENCES kisiler (kisi_id) ON DELETE RESTRICT,
    CONSTRAINT ck_noktalar_ad CHECK (char_length(ad) >= 3),
    CONSTRAINT ck_noktalar_tur CHECK (tur IN ('Mama', 'Su', 'MamaVeSu'))
);

CREATE TABLE besleme_kayitlari (
    kayit_id     integer GENERATED ALWAYS AS IDENTITY,
    nokta_id     integer   NOT NULL,
    kisi_id      integer   NOT NULL,
    mama_konuldu boolean   NOT NULL,
    su_konuldu   boolean   NOT NULL,
    aciklama     varchar(200),
    tarih        timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    CONSTRAINT pk_besleme_kayitlari PRIMARY KEY (kayit_id),
    CONSTRAINT fk_kayitlar_nokta FOREIGN KEY (nokta_id) REFERENCES besleme_noktalari (nokta_id) ON DELETE CASCADE,
    CONSTRAINT fk_kayitlar_kisi FOREIGN KEY (kisi_id) REFERENCES kisiler (kisi_id) ON DELETE RESTRICT,
    CONSTRAINT ck_kayitlar_bos_olamaz CHECK (mama_konuldu OR su_konuldu)
);

CREATE TABLE yarali_bildirimleri (
    bildirim_id       integer GENERATED ALWAYS AS IDENTITY,
    hayvan_turu_id    integer      NOT NULL,
    ilce_id           integer      NOT NULL,
    bildiren_kisi_id  integer      NOT NULL,
    ciddiyet          varchar(10)  NOT NULL DEFAULT 'Orta',
    aciklama          varchar(500) NOT NULL,
    konum_tarifi      varchar(150) NOT NULL,
    iletisim_telefonu varchar(25),
    durum             varchar(20)  NOT NULL DEFAULT 'Yeni',
    bildirim_tarihi   timestamp    NOT NULL DEFAULT LOCALTIMESTAMP,
    CONSTRAINT pk_yarali_bildirimleri PRIMARY KEY (bildirim_id),
    CONSTRAINT fk_bildirimler_hayvan FOREIGN KEY (hayvan_turu_id) REFERENCES hayvan_turleri (hayvan_turu_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bildirimler_ilce FOREIGN KEY (ilce_id) REFERENCES ilceler (ilce_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bildirimler_kisi FOREIGN KEY (bildiren_kisi_id) REFERENCES kisiler (kisi_id) ON DELETE RESTRICT,
    CONSTRAINT ck_bildirimler_ciddiyet CHECK (ciddiyet IN ('Hafif', 'Orta', 'Agir')),
    CONSTRAINT ck_bildirimler_durum CHECK (durum IN ('Yeni', 'EkipYolda', 'TedaviEdiliyor', 'Cozuldu')),
    CONSTRAINT ck_bildirimler_aciklama CHECK (char_length(aciklama) >= 10)
);

-- Bir bildirimin durumu ne zaman, kim tarafından değiştirildi?
CREATE TABLE bildirim_durum_gecmisi (
    gecmis_id   integer GENERATED ALWAYS AS IDENTITY,
    bildirim_id integer     NOT NULL,
    eski_durum  varchar(20),
    yeni_durum  varchar(20) NOT NULL,
    degistiren  name        NOT NULL DEFAULT session_user,
    tarih       timestamp   NOT NULL DEFAULT LOCALTIMESTAMP,
    CONSTRAINT pk_bildirim_durum_gecmisi PRIMARY KEY (gecmis_id),
    CONSTRAINT fk_gecmis_bildirim FOREIGN KEY (bildirim_id) REFERENCES yarali_bildirimleri (bildirim_id) ON DELETE CASCADE,
    CONSTRAINT ck_gecmis_durum_degisti CHECK (eski_durum IS DISTINCT FROM yeni_durum)
);

-- Sabit tanım verileri
INSERT INTO ilceler (ad) VALUES
    ('Ahmetli'), ('Akhisar'), ('Alaşehir'), ('Demirci'), ('Gölmarmara'), ('Gördes'),
    ('Kırkağaç'), ('Köprübaşı'), ('Kula'), ('Salihli'), ('Sarıgöl'), ('Saruhanlı'),
    ('Selendi'), ('Soma'), ('Şehzadeler'), ('Turgutlu'), ('Yunusemre');

INSERT INTO hayvan_turleri (kod, ad) VALUES
    ('Kedi', 'Kedi'), ('Kopek', 'Köpek'), ('Kus', 'Kuş'), ('Diger', 'Diğer');
