# Tryout Ujian Praktikum Minggu 8 — Basis Data PostgreSQL

**Studi Kasus:** Sistem Informasi Inventaris Toko Peralatan Outdoor & Camping (`db_outdoor_tryout`)

**Alat Kerja:** pgAdmin 4 & Terminal `psql` (Laragon)

## Ringkasan Paket Tryout

Tryout ini disusun dengan struktur, bobot, dan tingkat kesulitan yang setara dengan **Ujian Praktikum Minggu 8**. Karena ujian asli menggunakan sistem **undian acak 3 paket**, praktikan sangat disarankan mencoba **ketiga paket** secara mandiri (masing-masing dengan simulasi waktu 60 menit) agar siap menghadapi paket apa pun saat ujian.

| Paket Latihan | Topik Utama | File Persiapan Awal | Fokus Kompetensi |
| :--- | :--- | :--- | :--- |
| **Paket A** | **DDL & Integritas Skema** | Tidak perlu (buat dari nol) | `CREATE TABLE`, constraint *inline*, relasi `RESTRICT`/`CASCADE`, `ALTER`, `INDEX`, verifikasi `psql` & ERD |
| **Paket B** | **DML, Integritas & Transaksi** | `init_ddl_tryout.sql` | `INSERT/UPDATE/DELETE ... RETURNING`, 5 variasi `SELECT`, uji `RESTRICT` vs `CASCADE`, `BEGIN`/`ROLLBACK` |
| **Paket C** | **JOIN, Agregasi & Laporan** | `init_full_tryout.sql` | `INNER JOIN`, `LEFT JOIN` + agregasi (`COUNT`/`SUM`/`AVG`/`COALESCE`), `GROUP BY` ketat, `HAVING`, JOIN 3 tabel |

## Persiapan Awal & Aturan Wajib

> [!IMPORTANT]
> Pastikan layanan **PostgreSQL** pada Laragon sudah berjalan sebelum membuka **pgAdmin 4** atau terminal **`psql`**.

1. Buat database baru bernama `db_outdoor_tryout` dengan *encoding* `UTF8`. Jika ingin berpindah antar-paket pada database yang sama, hapus dan buat ulang database tersebut agar skema tetap bersih.
2. **Khusus Paket B:** Buka **Query Tool** pada `db_outdoor_tryout`, muat lalu jalankan seluruh isi file **`init_ddl_tryout.sql`** hingga selesai tanpa error sebelum mulai mengerjakan soal.
3. **Khusus Paket C:** Buka **Query Tool** pada `db_outdoor_tryout`, muat lalu jalankan seluruh isi file **`init_full_tryout.sql`** hingga selesai tanpa error sebelum mulai mengerjakan soal.
4. **Standar Sintaks PostgreSQL (Wajib Dipatuhi):**
   * Gunakan penamaan `snake_case` (huruf kecil dengan garis bawah).
   * Gunakan tanda kutip tunggal (`'...'`) untuk nilai teks dan tanggal.
   * **Dilarang** menggunakan *backtick* (`` ` ``) maupun perintah `USE nama_database;`.

## PAKET A — Perancangan DDL & Integritas Skema (100 Poin)

> [!NOTE]
> **Persiapan:** Paket A tidak memerlukan file inisialisasi. Seluruh database, tabel, dan indeks dibuat dari nol.

### 1. Pembuatan Database & 3 Tabel Berelasi (45 Poin)

Buat database `db_outdoor_tryout` (`UTF8`), lalu di dalam **Query Tool** database tersebut buat 3 tabel secara berurutan menggunakan `GENERATED ALWAYS AS IDENTITY` untuk kolom kunci utama. Seluruh *constraint* (`PRIMARY KEY`, `UNIQUE`, `CHECK`, dan `FOREIGN KEY`) cukup ditulis langsung (*inline*) di baris kolom **tanpa perlu memberi nama `CONSTRAINT` secara manual**.

#### a. Tabel `kategori_produk` (Tabel Induk)

| Nama Kolom | Tipe Data | Aturan / Constraint |
| :--- | :--- | :--- |
| `id_kategori` | `INTEGER` | `GENERATED ALWAYS AS IDENTITY`, `PRIMARY KEY` |
| `kode_kategori` | `VARCHAR(10)` | `NOT NULL`, `UNIQUE` |
| `nama_kategori` | `VARCHAR(80)` | `NOT NULL` |
| `area_display` | `VARCHAR(50)` | `NOT NULL` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` |

#### b. Tabel `produk` (Tabel Anak 1)

| Nama Kolom | Tipe Data | Aturan / Constraint |
| :--- | :--- | :--- |
| `id_produk` | `INTEGER` | `GENERATED ALWAYS AS IDENTITY`, `PRIMARY KEY` |
| `id_kategori` | `INTEGER` | `NOT NULL`, `REFERENCES kategori_produk (id_kategori)` dengan **`ON UPDATE CASCADE ON DELETE RESTRICT`** |
| `kode_produk` | `VARCHAR(20)` | `NOT NULL`, `UNIQUE` |
| `nama_produk` | `VARCHAR(150)` | `NOT NULL` |
| `merek` | `VARCHAR(100)` | `NOT NULL` |
| `tahun_rilis` | `SMALLINT` | `NOT NULL`, `CHECK` antara `2018` sampai `2030` |
| `stok` | `INTEGER` | `NOT NULL`, `DEFAULT 0`, `CHECK (stok >= 0)` |
| `harga_jual` | `NUMERIC(12, 2)` | `NOT NULL`, `CHECK (harga_jual >= 0.00)` |
| `aktif_dijual` | `BOOLEAN` | `NOT NULL`, `DEFAULT TRUE` |
| `catatan_produk` | `TEXT` | Opsional (*nullable*) |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` |

#### c. Tabel `riwayat_pengadaan` (Tabel Anak 2)

| Nama Kolom | Tipe Data | Aturan / Constraint |
| :--- | :--- | :--- |
| `id_pengadaan` | `INTEGER` | `GENERATED ALWAYS AS IDENTITY`, `PRIMARY KEY` |
| `id_produk` | `INTEGER` | `NOT NULL`, `REFERENCES produk (id_produk)` dengan **`ON UPDATE CASCADE ON DELETE CASCADE`** |
| `tanggal_masuk` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` |
| `jumlah_unit` | `INTEGER` | `NOT NULL`, `CHECK (jumlah_unit > 0)` |
| `total_biaya` | `NUMERIC(12, 2)` | `NOT NULL`, `DEFAULT 0.00`, `CHECK (total_biaya >= 0.00)` |
| `keterangan` | `TEXT` | `NOT NULL` |

### 2. Modifikasi Struktur & Indeks (20 Poin)

* Tambahkan kolom opsional `email_vendor VARCHAR(120)` yang bersifat `UNIQUE` pada tabel `produk` (tanpa perlu memberi nama constraint).
* Perlebar tipe kolom `nama_kategori` pada tabel `kategori_produk` menjadi `VARCHAR(120)`.
* Buat indeks bernama `idx_produk_nama` pada kolom `nama_produk` di tabel `produk`.

### 3. Uji Bukti Constraint Bekerja (15 Poin)

* Masukkan **1 data sah** ke tabel `kategori_produk`.
* Jalankan **1 perintah `INSERT`** ke tabel `produk` yang **sengaja melanggar** `CHECK` constraint (misalnya `stok = -3` atau `tahun_rilis = 2010`) hingga PostgreSQL menampilkan pesan error penolakan.

### 4. Verifikasi Terminal `psql` & ERD Tool (20 Poin)

* Hubungkan terminal `psql` ke `db_outdoor_tryout`, lalu tampilkan output perintah `\dt` dan `\d produk` (pastikan bagian `Indexes`, `Check constraints`, `Foreign-key constraints`, dan `Referenced by` tampil lengkap).
* Buka fitur **ERD For Database** pada `db_outdoor_tryout` di pgAdmin 4 untuk memverifikasi garis relasi 1:N (*Crow's Foot*) antartabel.

### Kunci Jawaban Paket A

```sql
-- 1. Pembuatan Database (dijalankan pada koneksi postgres)
CREATE DATABASE db_outdoor_tryout
    WITH OWNER = postgres ENCODING = 'UTF8';

-- Pindah ke Query Tool milik db_outdoor_tryout, lalu jalankan skrip berikut:

-- Tabel Induk: kategori_produk (Constraint inline tanpa nama)
CREATE TABLE kategori_produk (
    id_kategori   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kode_kategori VARCHAR(10) NOT NULL UNIQUE,
    nama_kategori VARCHAR(80) NOT NULL,
    area_display  VARCHAR(50) NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabel Anak 1: produk (ON DELETE RESTRICT ke kategori_produk)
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
    catatan_produk TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabel Anak 2: riwayat_pengadaan (ON DELETE CASCADE ke produk)
CREATE TABLE riwayat_pengadaan (
    id_pengadaan  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_produk     INTEGER NOT NULL REFERENCES produk (id_produk)
                      ON UPDATE CASCADE ON DELETE CASCADE,
    tanggal_masuk DATE NOT NULL DEFAULT CURRENT_DATE,
    jumlah_unit   INTEGER NOT NULL CHECK (jumlah_unit > 0),
    total_biaya   NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (total_biaya >= 0.00),
    keterangan    TEXT NOT NULL
);

-- 2. Modifikasi ALTER TABLE & CREATE INDEX (tanpa nama constraint)
ALTER TABLE produk
    ADD COLUMN email_vendor VARCHAR(120) UNIQUE;

ALTER TABLE kategori_produk
    ALTER COLUMN nama_kategori TYPE VARCHAR(120);

CREATE INDEX idx_produk_nama ON produk (nama_produk);

-- 3. Uji Bukti Constraint (HARUS GAGAL dengan error produk_stok_check)
INSERT INTO kategori_produk (kode_kategori, nama_kategori, area_display)
VALUES ('TND-01', 'Tenda & Shelter', 'Zona A1')
RETURNING id_kategori, kode_kategori;

INSERT INTO produk (id_kategori, kode_produk, nama_produk, merek, tahun_rilis, stok, harga_jual)
VALUES (1, 'PRD-TEST-01', 'Tenda Uji Negatif', 'Test Gear', 2025, -3, 500000.00);
-- Expected Error: new row for relation "produk" violates check constraint "produk_stok_check"
```

**Verifikasi Terminal `psql`:**

```sql
\c db_outdoor_tryout
\dt
\d produk
```

*Poin cek pada `\d produk` (nama otomatis PostgreSQL):* `produk_pkey`, `idx_produk_nama`, `produk_kode_produk_key`, `produk_email_vendor_key`, 3 check constraint (`produk_harga_jual_check`, `produk_stok_check`, `produk_tahun_rilis_check`), `produk_id_kategori_fkey` (`ON DELETE RESTRICT`), dan `Referenced by` `riwayat_pengadaan` (`ON DELETE CASCADE`).

## PAKET B — Manipulasi Data (DML), Integritas & Transaksi (100 Poin)

> [!IMPORTANT]
> **Persiapan Wajib:** Buat database `db_outdoor_tryout`, buka Query Tool pada database tersebut, lalu jalankan file **`init_ddl_tryout.sql`** hingga berhasil sebelum mengerjakan soal di bawah ini.

### 1. Operasi `INSERT ... RETURNING` (25 Poin)

* Masukkan **4 kategori** ke `kategori_produk` (1 perintah *single-row*, diikuti 1 perintah *multi-row* berisi 3 baris) dengan klausa `RETURNING id_kategori, kode_kategori, nama_kategori;`. **Biarkan kategori ke-4 kosong** tanpa data produk.
* Masukkan **6 data produk** ke tabel `produk` yang tersebar pada `id_kategori` `1`, `2`, dan `3` (minimal **2 baris** memiliki `email_vendor` bernilai `NULL`, dan minimal **1 baris** memiliki `aktif_dijual = FALSE`), akhiri dengan `RETURNING id_produk, kode_produk, nama_produk;`.
* Masukkan **3 catatan** ke `riwayat_pengadaan` yang merujuk pada `id_produk = 1` (2 baris) dan `id_produk = 6` (1 baris), akhiri dengan `RETURNING`.

### 2. Operasi `SELECT` Lanjutan — 5 Variasi (25 Poin)

* **Kueri 1:** Tampilkan `kode_produk`, `nama_produk`, dan `harga_jual` menggunakan alias kolom teks yang rapi, urutkan dari harga tertinggi ke terendah.
* **Kueri 2:** Cari produk yang namanya mengandung kata `'tenda'` atau `'carrier'` (ditulis huruf kecil semua) menggunakan operator `ILIKE`.
* **Kueri 3:** Filter produk yang berstatus `aktif_dijual = TRUE` dan memiliki `harga_jual BETWEEN 150000.00 AND 750000.00`.
* **Kueri 4:** Tampilkan semua produk yang belum memiliki `email_vendor` (gunakan `IS NULL`).
* **Kueri 5:** Tampilkan 3 produk dengan stok terbanyak menggunakan `ORDER BY stok DESC LIMIT 3 OFFSET 0`.

### 3. Operasi `UPDATE` Presisi & Uji `DELETE` (30 Poin)

* **`UPDATE` Presisi:** Ubah nilai `stok`, `aktif_dijual = TRUE`, dan `email_vendor` pada 1 data produk spesifik menggunakan `WHERE id_produk = 4`, akhiri dengan `RETURNING`.
* **Uji 3A (`ON DELETE RESTRICT`):** Coba hapus data `kategori_produk` dengan `WHERE id_kategori = 1` hingga PostgreSQL menampilkan pesan penolakan.
* **Uji 3B (`ON DELETE CASCADE`):** Hapus data `produk` dengan `WHERE id_produk = 6` menggunakan `RETURNING`, lalu jalankan `SELECT * FROM riwayat_pengadaan;` untuk membuktikan catatan pengadaan milik `id_produk = 6` ikut terhapus otomatis.
* **Uji 3C (Hapus Induk Kosong):** Hapus data `kategori_produk` ke-4 (`WHERE id_kategori = 4`) hingga berhasil dengan `RETURNING`.

### 4. Uji Transaksi Aman — TCL (20 Poin)

Jalankan rangkaian transaksi berikut secara berurutan:

1. Mulai transaksi dengan `BEGIN;`.
2. Ubah seluruh `harga_jual` pada tabel `produk` menjadi `0.00`.
3. Cek hasilnya menggunakan `SELECT` (harga sementara menjadi `0.00`).
4. Batalkan perubahan dengan `ROLLBACK;`.
5. Cek ulang menggunakan `SELECT` untuk membuktikan seluruh harga telah kembali normal.

### Kunci Jawaban Paket B

```sql
-- Reset jika ingin mengulang dari awal:
-- TRUNCATE TABLE riwayat_pengadaan, produk, kategori_produk RESTART IDENTITY CASCADE;

-- 1A. INSERT kategori_produk (Single-Row + Multi-Row)
INSERT INTO kategori_produk (kode_kategori, nama_kategori, area_display)
VALUES ('TND-01', 'Tenda & Shelter', 'Zona A1')
RETURNING id_kategori, kode_kategori, nama_kategori;

INSERT INTO kategori_produk (kode_kategori, nama_kategori, area_display)
VALUES
    ('TAS-02', 'Tas & Carrier',       'Zona B1'),
    ('MSK-03', 'Peralatan Masak',     'Zona C1'),
    ('NAV-04', 'Navigasi & Survival', 'Zona D1')
RETURNING id_kategori, kode_kategori, nama_kategori;

-- 1B. INSERT 6 data produk (kategori 4 dibiarkan kosong)
INSERT INTO produk (
    id_kategori, kode_produk, nama_produk, merek,
    tahun_rilis, stok, harga_jual, aktif_dijual, email_vendor, catatan_produk
)
VALUES
    (1, 'PRD-001', 'Tenda Dome 2P Ultralight',   'Eiger',      2025, 20,  850000.00, TRUE,  'supply@eiger.co.id',     'Frame alloy ringan'),
    (1, 'PRD-002', 'Tenda Kapasitas 4P Family',  'Consina',    2024, 15, 1250000.00, TRUE,  NULL,                     'Double layer'),
    (2, 'PRD-003', 'Carrier 60L Expedition',     'Eiger',      2025, 18,  720000.00, TRUE,  'distribusi@eiger.co.id', 'Termasuk rain cover'),
    (2, 'PRD-004', 'Daypack 25L Harian',         'Consina',    2024,  0,  360000.00, FALSE, NULL,                     'Stok kosong sementara'),
    (3, 'PRD-005', 'Kompor Portable Lipat',      'Arei',       2026, 28,  220000.00, TRUE,  'vendor@arei.id',         NULL),
    (3, 'PRD-006', 'Nesting Set Aluminium 3in1', 'Naturehike', 2025, 12,  280000.00, TRUE,  NULL,                     'Ringkas 2 orang')
RETURNING id_produk, kode_produk, nama_produk;

-- 1C. INSERT 3 data riwayat_pengadaan (merujuk id_produk = 1 dan id_produk = 6)
INSERT INTO riwayat_pengadaan (id_produk, tanggal_masuk, jumlah_unit, total_biaya, keterangan)
VALUES
    (1, '2026-10-10', 15, 9750000.00, 'Pengadaan awal tenda'),
    (1, '2026-11-12',  5, 3250000.00, 'Restok tambahan tenda'),
    (6, '2026-11-20', 12, 2400000.00, 'Pengadaan nesting set')
RETURNING id_pengadaan, id_produk, jumlah_unit, total_biaya;

-- 2. Lima Variasi SELECT
-- Kueri 1
SELECT
    kode_produk AS "Kode Produk",
    nama_produk AS "Nama Produk",
    harga_jual  AS "Harga Jual"
FROM produk
ORDER BY harga_jual DESC;

-- Kueri 2
SELECT id_produk, kode_produk, nama_produk, merek
FROM produk
WHERE nama_produk ILIKE '%tenda%' OR nama_produk ILIKE '%carrier%';

-- Kueri 3
SELECT kode_produk, nama_produk, harga_jual, aktif_dijual
FROM produk
WHERE aktif_dijual = TRUE
  AND harga_jual BETWEEN 150000.00 AND 750000.00;

-- Kueri 4
SELECT id_produk, kode_produk, nama_produk, email_vendor
FROM produk
WHERE email_vendor IS NULL;

-- Kueri 5
SELECT kode_produk, nama_produk, stok
FROM produk
ORDER BY stok DESC
LIMIT 3 OFFSET 0;

-- 3. UPDATE Presisi & 3 Uji DELETE
UPDATE produk
SET
    stok = 14,
    aktif_dijual = TRUE,
    email_vendor = 'order@consina.id'
WHERE id_produk = 4
RETURNING id_produk, nama_produk, stok, aktif_dijual, email_vendor;

-- Uji 3A (HARUS GAGAL - violates foreign key constraint "produk_id_kategori_fkey")
DELETE FROM kategori_produk WHERE id_kategori = 1;

-- Uji 3B (BERHASIL - riwayat_pengadaan milik id_produk = 6 ikut terhapus otomatis)
DELETE FROM produk WHERE id_produk = 6
RETURNING id_produk, kode_produk, nama_produk;

SELECT * FROM riwayat_pengadaan; -- Hanya tersisa 2 baris milik id_produk = 1

-- Uji 3C (BERHASIL - kategori 4 kosong)
DELETE FROM kategori_produk WHERE id_kategori = 4
RETURNING id_kategori, kode_kategori, nama_kategori;

-- 4. Uji Transaksi ROLLBACK
BEGIN;
UPDATE produk SET harga_jual = 0.00;
SELECT id_produk, nama_produk, harga_jual FROM produk; -- Sementara 0.00
ROLLBACK;
SELECT id_produk, nama_produk, harga_jual FROM produk; -- Kembali ke harga asli
```

## PAKET C — JOIN Lanjutan, Agregasi & Laporan Analitik (100 Poin)

> [!IMPORTANT]
> **Persiapan Wajib:** Buat database `db_outdoor_tryout`, buka Query Tool pada database tersebut, lalu jalankan file **`init_full_tryout.sql`** hingga berhasil sebelum mengerjakan soal di bawah ini.

Susun **5 kueri laporan analitik** di PostgreSQL. Wajib menggunakan **alias tabel** yang jelas pada setiap kolom untuk mencegah error *ambiguous column*.

### 1. Daftar Produk & Kategori — `INNER JOIN` + Filter `ILIKE` (20 Poin)

Tampilkan kolom `kode_produk`, `nama_produk`, `merek`, `stok`, `harga_jual`, `kode_kategori`, `nama_kategori`, dan `area_display` untuk semua produk yang:

* berstatus `aktif_dijual = TRUE`, **dan**
* namanya mengandung kata `'tenda'` **atau** mereknya mengandung kata `'eiger'` (tidak peka huruf besar/kecil).

Urutkan hasil berdasarkan `kode_kategori ASC, nama_produk ASC`.

### 2. Rekapitulasi Statistik per Kategori — `LEFT JOIN` + Agregasi + `GROUP BY` (25 Poin)

Tampilkan **seluruh** kategori produk (termasuk kategori yang belum memiliki produk, yaitu `NAV-05`) beserta kolom hasil agregasi berikut:

* `jumlah_jenis_produk`: jumlah jenis produk per kategori (gunakan `COUNT` yang akurat agar kategori kosong bernilai `0`, bukan `1`),
* `total_stok`: jumlah seluruh stok (`SUM` dengan `COALESCE` ke `0`),
* `rata_rata_harga`: rata-rata harga jual dibulatkan 2 angka desimal (`ROUND(AVG(...), 2)` dengan `COALESCE` ke `0.00`),
* `total_nilai_aset`: total nilai stok (`SUM(stok * harga_jual)` dengan `COALESCE` ke `0.00`).

Urutkan hasil dari `total_nilai_aset DESC`.

### 3. Filter Hasil Agregasi — `HAVING` (20 Poin)

Dari kueri rekapitulasi per kategori, tampilkan **hanya** kategori yang memiliki `total_stok >= 30` unit. Urutkan dari `total_stok DESC`.

### 4. Laporan Riwayat Pengadaan 3 Tabel — Multi-Table `INNER JOIN` (20 Poin)

Gabungkan tabel `riwayat_pengadaan`, `produk`, dan `kategori_produk` untuk menampilkan `tanggal_masuk`, `kode_produk`, `nama_produk`, `nama_kategori`, `jumlah_unit`, `total_biaya`, dan `keterangan`. Urutkan dari `tanggal_masuk DESC`.

### 5. Deteksi Produk Belum Pernah Diadakan — `LEFT JOIN` + `IS NULL` (15 Poin)

Tampilkan `kode_produk`, `nama_produk`, `stok`, dan `aktif_dijual` untuk seluruh produk yang **belum memiliki satu pun catatan** di tabel `riwayat_pengadaan`.

### Kunci Jawaban Paket C

```sql
-- 1. INNER JOIN + Filter ILIKE
SELECT
    p.kode_produk,
    p.nama_produk,
    p.merek,
    p.stok,
    p.harga_jual,
    k.kode_kategori,
    k.nama_kategori,
    k.area_display
FROM produk p
INNER JOIN kategori_produk k ON p.id_kategori = k.id_kategori
WHERE p.aktif_dijual = TRUE
  AND (p.nama_produk ILIKE '%tenda%' OR p.merek ILIKE '%eiger%')
ORDER BY k.kode_kategori ASC, p.nama_produk ASC;
-- Expected: 4 baris (Kompor Portable Lipat, Carrier 60L Expedition,
--           Tenda Dome 2P Ultralight, Tenda Kapasitas 4P Family)

-- 2. LEFT JOIN + Agregasi + GROUP BY Ketat ANSI SQL
SELECT
    k.id_kategori,
    k.kode_kategori,
    k.nama_kategori,
    k.area_display,
    COUNT(p.id_produk) AS jumlah_jenis_produk,
    COALESCE(SUM(p.stok), 0) AS total_stok,
    COALESCE(ROUND(AVG(p.harga_jual), 2), 0.00) AS rata_rata_harga,
    COALESCE(SUM(p.stok * p.harga_jual), 0.00) AS total_nilai_aset
FROM kategori_produk k
LEFT JOIN produk p ON k.id_kategori = p.id_kategori
GROUP BY
    k.id_kategori,
    k.kode_kategori,
    k.nama_kategori,
    k.area_display
ORDER BY total_nilai_aset DESC, k.kode_kategori ASC;
-- Expected 5 baris:
-- TND-01 : 3 jenis | 60 stok | avg 760000.00 | aset 40250000.00
-- TAS-02 : 2 jenis | 34 stok | avg 880000.00 | aset 30960000.00
-- MSK-03 : 2 jenis | 24 stok | avg 250000.00 | aset  5880000.00
-- PNC-04 : 1 jenis | 12 stok | avg 165000.00 | aset  1980000.00
-- NAV-05 : 0 jenis |  0 stok | avg      0.00 | aset        0.00

-- 3. Filter Hasil Agregasi dengan HAVING (total_stok >= 30)
SELECT
    k.kode_kategori,
    k.nama_kategori,
    COUNT(p.id_produk) AS jumlah_jenis_produk,
    COALESCE(SUM(p.stok), 0) AS total_stok
FROM kategori_produk k
LEFT JOIN produk p ON k.id_kategori = p.id_kategori
GROUP BY k.id_kategori, k.kode_kategori, k.nama_kategori
HAVING COALESCE(SUM(p.stok), 0) >= 30
ORDER BY total_stok DESC;
-- Expected 2 baris: TND-01 (60 stok) dan TAS-02 (34 stok)

-- 4. Multi-Table INNER JOIN (3 Tabel)
SELECT
    r.tanggal_masuk,
    p.kode_produk,
    p.nama_produk,
    k.nama_kategori,
    r.jumlah_unit,
    r.total_biaya,
    r.keterangan
FROM riwayat_pengadaan r
INNER JOIN produk p ON r.id_produk = p.id_produk
INNER JOIN kategori_produk k ON p.id_kategori = k.id_kategori
ORDER BY r.tanggal_masuk DESC;
-- Expected: 5 baris riwayat pengadaan lengkap dengan nama produk dan kategorinya

-- 5. Anti-Join: Produk Belum Pernah Diadakan (LEFT JOIN + IS NULL)
SELECT
    p.kode_produk,
    p.nama_produk,
    p.stok,
    p.aktif_dijual
FROM produk p
LEFT JOIN riwayat_pengadaan r ON p.id_produk = r.id_produk
WHERE r.id_pengadaan IS NULL
ORDER BY p.kode_produk ASC;
-- Expected 4 baris: PRD-002 (Tenda 4P), PRD-003 (Flysheet),
--                   PRD-005 (Daypack 25L), PRD-007 (Nesting Set)
```

## Daftar Cek Mandiri (Self-Check)

> [!TIP]
> Biasakan mengambil tangkapan layar (*screenshot*) yang memuat **kueri SQL** beserta **panel hasil (Data Output / Messages)** atau **output terminal `psql`** sebagai latihan standar pengumpulan ujian.

* **Paket A:** Skrip `CREATE TABLE`, `ALTER TABLE`, & `CREATE INDEX` berjalan tanpa error; `INSERT` uji `CHECK` ditolak PostgreSQL; `\dt` dan `\d produk` di `psql` menampilkan seluruh constraint; garis 1:N tampil di **ERD For Database**.
* **Paket B:** Seluruh `INSERT/UPDATE/DELETE` memakai `RETURNING`; ke-5 variasi `SELECT` berjalan lancar; `ON DELETE RESTRICT` menolak hapus kategori berisi; `ON DELETE CASCADE` ikut menghapus riwayat pengadaan; harga kembali normal setelah `ROLLBACK`.
* **Paket C:** Tidak ada error *ambiguous column* maupun `GROUP BY`; kategori kosong `NAV-05` tetap muncul dengan nilai `0` / `0.00`; hasil filter `HAVING`, JOIN 3 tabel, dan anti-join `IS NULL` sesuai data pada `init_full_tryout.sql`.
