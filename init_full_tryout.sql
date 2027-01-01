-- =====================================================================
-- FILE PERSIAPAN TRYOUT UJIAN MINGGU 8 — PAKET C (JOIN & AGREGASI)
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

-- 2. Tabel Anak 1: produk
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

-- 3. Tabel Anak 2: riwayat_pengadaan
CREATE TABLE riwayat_pengadaan (
    id_pengadaan  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_produk     INTEGER NOT NULL REFERENCES produk (id_produk)
                      ON UPDATE CASCADE ON DELETE CASCADE,
    tanggal_masuk DATE NOT NULL DEFAULT CURRENT_DATE,
    jumlah_unit   INTEGER NOT NULL CHECK (jumlah_unit > 0),
    total_biaya   NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (total_biaya >= 0.00),
    keterangan    TEXT NOT NULL
);

CREATE INDEX idx_produk_nama ON produk (nama_produk);

-- =====================================================================
-- DATA AWAL (SEED DATA) — 5 Kategori (1 Kosong), 8 Produk, 5 Pengadaan
-- =====================================================================

-- 5 Kategori Produk (NAV-05 sengaja dibiarkan kosong untuk uji LEFT JOIN)
INSERT INTO kategori_produk (kode_kategori, nama_kategori, area_display)
VALUES
    ('TND-01', 'Tenda & Shelter',     'Zona A1'),
    ('TAS-02', 'Tas & Carrier',       'Zona B1'),
    ('MSK-03', 'Peralatan Masak',     'Zona C1'),
    ('PNC-04', 'Penerangan & Tidur',  'Zona D1'),
    ('NAV-05', 'Navigasi & Survival', 'Zona E1');

-- 8 Data Produk (tersebar di kategori 1 s.d. 4)
INSERT INTO produk (
    id_kategori, kode_produk, nama_produk, merek,
    tahun_rilis, stok, harga_jual, aktif_dijual, email_vendor, catatan_produk
)
VALUES
    (1, 'PRD-001', 'Tenda Dome 2P Ultralight',   'Eiger',      2025, 20,  850000.00, TRUE,  'supply@eiger.co.id',     'Frame alloy ringan'),
    (1, 'PRD-002', 'Tenda Kapasitas 4P Family',  'Consina',    2024, 15, 1250000.00, TRUE,  NULL,                     'Double layer anti hujan'),
    (1, 'PRD-003', 'Flysheet Waterproof 3x3m',   'Arei',       2025, 25,  180000.00, FALSE, 'vendor@arei.id',         'Sedang direvisi seri baru'),
    (2, 'PRD-004', 'Carrier 60L Expedition',     'Eiger',      2025, 18, 1400000.00, TRUE,  'distribusi@eiger.co.id', 'Sudah termasuk rain cover'),
    (2, 'PRD-005', 'Daypack 25L Harian',         'Consina',    2024, 16,  360000.00, TRUE,  NULL,                     'Cocok untuk tektok'),
    (3, 'PRD-006', 'Kompor Portable Lipat',      'Eiger',      2026, 14,  220000.00, TRUE,  'gear@eiger.co.id',       'Kompatibel gas hi-cook'),
    (3, 'PRD-007', 'Nesting Set Aluminium 3in1', 'Naturehike', 2025, 10,  280000.00, TRUE,  NULL,                     'Ringkas untuk 2 orang'),
    (4, 'PRD-008', 'Headlamp LED Rechargeable',  'Arei',       2026, 12,  165000.00, TRUE,  'sales@arei.id',          'Port pengisian USB-C');

-- 5 Riwayat Pengadaan (hanya untuk id_produk 1, 4, 6, 8; id_produk 2, 3, 5, 7 belum pernah diadakan)
INSERT INTO riwayat_pengadaan (id_produk, tanggal_masuk, jumlah_unit, total_biaya, keterangan)
VALUES
    (1, '2026-10-05', 15,  9750000.00, 'Pengadaan stok awal musim pendakian'),
    (4, '2026-10-18', 12, 12600000.00, 'Restok carrier seri ekspedisi'),
    (6, '2026-11-02', 14,  2100000.00, 'Pengadaan kompor lipat batch baru'),
    (1, '2026-11-14',  5,  3250000.00, 'Tambahan stok tenda 2P'),
    (8, '2026-11-25', 12,  1320000.00, 'Pengadaan headlamp LED perdana');