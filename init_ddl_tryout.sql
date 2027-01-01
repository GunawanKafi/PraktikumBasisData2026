-- =====================================================================
-- FILE PERSIAPAN TRYOUT UJIAN MINGGU 8 — PAKET B (DML)
-- Studi Kasus : Sistem Informasi Inventaris Toko Peralatan Outdoor & Camping
-- Database    : db_outdoor_tryout
-- Petunjuk    : Buat database db_outdoor_tryout terlebih dahulu, lalu
--               jalankan seluruh skrip ini pada Query Tool db_outdoor_tryout.
-- =====================================================================

DROP TABLE IF EXISTS riwayat_pengadaan, produk, kategori_produk CASCADE;

-- 1. Tabel Induk: kategori_produk
CREATE TABLE kategori_produk (
    id_kategori   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kode_kategori VARCHAR(10) NOT NULL UNIQUE,
    nama_kategori VARCHAR(120) NOT NULL,
    area_display  VARCHAR(50) NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Tabel Anak 1: produk (ON DELETE RESTRICT ke kategori_produk)
CREATE TABLE produk (
    id_produk      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_kategori    INTEGER NOT NULL REFERENCES kategori_produk (id_kategori)
                       ON UPDATE CASCADE ON DELETE RESTRICT,
    kode_produk    VARCHAR(20) NOT NULL UNIQUE,
    nama_produk    VARCHAR(150) NOT NULL,
    merek          VARCHAR(100) NOT NULL,
    tahun_rilis    SMALLINT NOT NULL CHECK (tahun_rilis BETWEEN 2018 AND 2030),
    stok           INTEGER NOT NULL DEFAULT 0 CHECK (stok >= 0),
    harga_jual     NUMERIC(12, 2) NOT NULL CHECK (harga_jual >= 0.00),
    aktif_dijual   BOOLEAN NOT NULL DEFAULT TRUE,
    email_vendor   VARCHAR(120) UNIQUE,
    catatan_produk TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 3. Tabel Anak 2: riwayat_pengadaan (ON DELETE CASCADE ke produk)
CREATE TABLE riwayat_pengadaan (
    id_pengadaan  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_produk     INTEGER NOT NULL REFERENCES produk (id_produk)
                      ON UPDATE CASCADE ON DELETE CASCADE,
    tanggal_masuk DATE NOT NULL DEFAULT CURRENT_DATE,
    jumlah_unit   INTEGER NOT NULL CHECK (jumlah_unit > 0),
    total_biaya   NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (total_biaya >= 0.00),
    keterangan    TEXT NOT NULL
);

-- 4. Indeks Pencarian Nama Produk
CREATE INDEX idx_produk_nama ON produk (nama_produk);