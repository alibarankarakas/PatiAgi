-- 08: İndeksin etkisini ölçme. Geçici tablolarda çalışır, gerçek verilere dokunmaz.
-- "Execution Time" satırlarını karşılaştır.
\set ON_ERROR_STOP on
\pset pager off

CREATE TEMP TABLE test_kayitlari AS
SELECT g AS kayit_id,
       (g % 1000) + 1 AS nokta_id,
       LOCALTIMESTAMP - (g || ' minutes')::interval AS tarih
FROM generate_series(1, 500000) g;
ANALYZE test_kayitlari;

\echo '===== İNDEKS YOK ====='
EXPLAIN (ANALYZE, COSTS OFF)
SELECT * FROM test_kayitlari WHERE nokta_id = 42 ORDER BY tarih DESC LIMIT 20;

CREATE INDEX ON test_kayitlari (nokta_id, tarih DESC);
ANALYZE test_kayitlari;

\echo '===== İNDEKS VAR (nokta_id, tarih DESC) ====='
EXPLAIN (ANALYZE, COSTS OFF)
SELECT * FROM test_kayitlari WHERE nokta_id = 42 ORDER BY tarih DESC LIMIT 20;

DROP TABLE test_kayitlari;
