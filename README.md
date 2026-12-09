# Kunci Jawaban Tugas Praktik Modul 3: Perancangan DDL & Relasi Tabel

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Modern%20SQL-336791?style=flat&logo=postgresql&logoColor=white)
![Modul](https://img.shields.io/badge/Modul-3%20DDL%20%26%20Relasi-2563eb?style=flat)
![Edisi](https://img.shields.io/badge/Edisi-Asisten%20Praktikum-16a34a?style=flat)

**Studi Kasus Berkesinambungan:** Sistem Informasi Inventaris & Perpustakaan Kampus  
**Nama Basis Data:** `db_perpustakaan_kampus`  
**Standar Penulisan:** PostgreSQL Modern (`snake_case`, kutip tunggal `'...'` untuk literal, tanpa *backtick*, dan penamaan *constraint* eksplisit: `pk_...`, `fk_...`, `uq_...`, `chk_...`).

---

## Daftar Isi

1. [Pembuatan Database & Skrip `CREATE TABLE` Berurutan](#1-pembuatan-database--skrip-create-table-berurutan)
2. [Skrip Modifikasi Skema (`ALTER TABLE` & `CREATE INDEX`)](#2-skrip-modifikasi-skema-alter-table--create-index)
3. [Kunci Jawaban Verifikasi Visual & Terminal](#3-kunci-jawaban-verifikasi-visual--terminal)
4. [Catatan Pengecekan Asisten (*Common Pitfalls*)](#4-catatan-pengecekan-asisten-common-pitfalls)

---

## 1. Pembuatan Database & Skrip `CREATE TABLE` Berurutan

### A. Pembuatan Database & Aturan Berpindah Database

Jalankan perintah berikut pada koneksi bawaan `postgres` melalui **Query Tool** di pgAdmin 4 atau terminal `psql`:

```sql
CREATE DATABASE db_perpustakaan_kampus
    WITH
    OWNER = postgres
    ENCODING = 'UTF8';
```

> [!IMPORTANT]
> **Aturan Berpindah Database di PostgreSQL**  
> PostgreSQL **tidak mengenal perintah `USE db_perpustakaan_kampus;`** seperti pada MySQL karena setiap sesi koneksi terikat pada satu database spesifik. Sebelum menjalankan skrip `CREATE TABLE`, praktikan wajib berpindah koneksi dengan salah satu cara berikut:
> - **pgAdmin 4:** Klik kanan pada `Databases` → pilih **Refresh**, lalu klik kanan langsung pada **`db_perpustakaan_kampus`** → pilih **Query Tool** (pastikan judul tab editor menampilkan `db_perpustakaan_kampus`).
> - **Terminal `psql`:** Jalankan *meta-command* `\c db_perpustakaan_kampus` hingga *prompt* terminal berubah menjadi `db_perpustakaan_kampus=#`.

### B. Skrip `CREATE TABLE` Berurutan (Induk ke Anak)

Eksekusi seluruh skrip berikut secara berurutan di dalam database **`db_perpustakaan_kampus`** agar referensi *Foreign Key* valid saat dibuat:

```sql
-- ============================================================================
-- 1. TABEL INDUK (PARENT TABLE): kategori_buku
-- ============================================================================
CREATE TABLE kategori_buku (
    id_kategori   INTEGER GENERATED ALWAYS AS IDENTITY,
    kode_kategori VARCHAR(10) NOT NULL,
    nama_kategori VARCHAR(80) NOT NULL,
    lokasi_rak    VARCHAR(50) NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_kategori_buku PRIMARY KEY (id_kategori),
    CONSTRAINT uq_kategori_buku_kode UNIQUE (kode_kategori)
);

-- ============================================================================
-- 2. TABEL ANAK 1 (CHILD TABLE 1): buku
--    Relasi ke kategori_buku -> ON UPDATE CASCADE ON DELETE RESTRICT
-- ============================================================================
CREATE TABLE buku (
    id_buku          INTEGER GENERATED ALWAYS AS IDENTITY,
    id_kategori      INTEGER NOT NULL,
    kode_isbn        VARCHAR(20) NOT NULL,
    judul_buku       VARCHAR(150) NOT NULL,
    penulis          VARCHAR(100) NOT NULL,
    tahun_terbit     SMALLINT NOT NULL,
    jumlah_eksemplar INTEGER NOT NULL DEFAULT 0,
    harga_satuan     NUMERIC(12, 2) NOT NULL,
    status_tersedia  BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_buku PRIMARY KEY (id_buku),
    CONSTRAINT uq_buku_isbn UNIQUE (kode_isbn),
    CONSTRAINT chk_buku_tahun_terbit CHECK (tahun_terbit BETWEEN 1900 AND 2100),
    CONSTRAINT chk_buku_jumlah_eksemplar CHECK (jumlah_eksemplar >= 0),
    CONSTRAINT chk_buku_harga_satuan CHECK (harga_satuan >= 0.00),
    CONSTRAINT fk_buku_kategori FOREIGN KEY (id_kategori)
        REFERENCES kategori_buku (id_kategori)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- ============================================================================
-- 3. TABEL ANAK 2 (CHILD TABLE 2): riwayat_perawatan_buku
--    Relasi ke buku -> ON UPDATE CASCADE ON DELETE CASCADE
-- ============================================================================
CREATE TABLE riwayat_perawatan_buku (
    id_perawatan      INTEGER GENERATED ALWAYS AS IDENTITY,
    id_buku           INTEGER NOT NULL,
    tanggal_perbaikan DATE NOT NULL DEFAULT CURRENT_DATE,
    catatan_tindakan  TEXT NOT NULL,
    biaya_perbaikan   NUMERIC(10, 2) NOT NULL DEFAULT 0.00,

    CONSTRAINT pk_riwayat_perawatan_buku PRIMARY KEY (id_perawatan),
    CONSTRAINT chk_perawatan_biaya CHECK (biaya_perbaikan >= 0.00),
    CONSTRAINT fk_perawatan_buku FOREIGN KEY (id_buku)
        REFERENCES buku (id_buku)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);
```

---

## 2. Skrip Modifikasi Skema (`ALTER TABLE` & `CREATE INDEX`)

Jalankan skrip berikut pada **Query Tool** database `db_perpustakaan_kampus` setelah ketiga tabel terbentuk:

```sql
-- 1. Menambahkan kolom opsional email_donatur dan sinopsis ke tabel buku
ALTER TABLE buku
    ADD COLUMN email_donatur VARCHAR(120),
    ADD COLUMN sinopsis TEXT;

-- 2. Menambahkan constraint UNIQUE eksplisit pada kolom email_donatur
ALTER TABLE buku
    ADD CONSTRAINT uq_buku_email_donatur UNIQUE (email_donatur);

-- 3. Memperluas kapasitas kolom nama_kategori dari VARCHAR(80) menjadi VARCHAR(120)
ALTER TABLE kategori_buku
    ALTER COLUMN nama_kategori TYPE VARCHAR(120);

-- 4. Membuat indeks pencarian cepat pada kolom judul_buku
CREATE INDEX idx_buku_judul ON buku (judul_buku);
```

---

## 3. Kunci Jawaban Verifikasi Visual & Terminal

### A. Visualisasi ERD Tool (*Crow's Foot*) di pgAdmin 4

**Langkah Memunculkan ERD:**
1. Pada panel **Object Explorer** di sisi kiri, klik kanan pada `db_perpustakaan_kampus` → pilih **Refresh**.
2. Klik kanan kembali pada `db_perpustakaan_kampus` → pilih **ERD For Database** (alternatif: buka `Schemas` → `public` → klik kanan `Tables` → **ERD For Tables**).
3. Klik ikon **Auto Align** pada toolbar atas untuk merapikan tata letak, lalu gunakan **Save as Image** untuk menyimpan bukti diagram `.png`.

**Checklist Visual yang Wajib Diperiksa Asisten:**
- [ ] Ketiga tabel (`kategori_buku`, `buku`, `riwayat_perawatan_buku`) tampil lengkap beserta kolom tambahan `email_donatur` dan `sinopsis` pada `buku`, serta tipe `character varying(120)` pada `kategori_buku.nama_kategori`.
- [ ] Garis relasi **1:N (*Crow's Foot*)** menghubungkan sisi *One* (`|`) pada `kategori_buku` ke sisi *Many* (`∈`) pada `buku`.
- [ ] Garis relasi **1:N (*Crow's Foot*)** menghubungkan sisi *One* (`|`) pada `buku` ke sisi *Many* (`∈`) pada `riwayat_perawatan_buku`.
- [ ] Ikon **Primary Key (PK)** tampil pada `id_kategori`, `id_buku`, dan `id_perawatan`.
- [ ] Ikon **Foreign Key (FK)** tampil pada `buku.id_kategori` dan `riwayat_perawatan_buku.id_buku`.

### B. Verifikasi Struktur via Terminal `psql`

Masuk ke konsol PostgreSQL melalui Terminal Laragon:

```bash
psql -h localhost -p 5432 -U postgres
```

Jalankan urutan *meta-command* berikut di dalam `psql`:

```sql
\c db_perpustakaan_kampus
\dt
\d buku
```

**Contoh Output yang Diharapkan (`\dt`):**

```text
                       List of relations
 Schema |          Name          | Type  |  Owner
--------+------------------------+-------+----------
 public | buku                   | table | postgres
 public | kategori_buku          | table | postgres
 public | riwayat_perawatan_buku | table | postgres
(3 rows)
```

**Contoh Output yang Diharapkan (`\d buku`):**

```text
                                                Table "public.buku"
      Column      |           Type           | Collation | Nullable |                 Default
------------------+--------------------------+-----------+----------+------------------------------------------
 id_buku          | integer                  |           | not null | generated always as identity
 id_kategori      | integer                  |           | not null |
 kode_isbn        | character varying(20)    |           | not null |
 judul_buku       | character varying(150)   |           | not null |
 penulis          | character varying(100)   |           | not null |
 tahun_terbit     | smallint                 |           | not null |
 jumlah_eksemplar | integer                  |           | not null | 0
 harga_satuan     | numeric(12,2)            |           | not null |
 status_tersedia  | boolean                  |           | not null | true
 created_at       | timestamp with time zone |           | not null | CURRENT_TIMESTAMP
 email_donatur    | character varying(120)   |           |          |
 sinopsis         | text                     |           |          |
Indexes:
    "pk_buku" PRIMARY KEY, btree (id_buku)
    "idx_buku_judul" btree (judul_buku)
    "uq_buku_email_donatur" UNIQUE CONSTRAINT, btree (email_donatur)
    "uq_buku_isbn" UNIQUE CONSTRAINT, btree (kode_isbn)
Check constraints:
    "chk_buku_harga_satuan" CHECK (harga_satuan >= 0.00)
    "chk_buku_jumlah_eksemplar" CHECK (jumlah_eksemplar >= 0)
    "chk_buku_tahun_terbit" CHECK (tahun_terbit >= 1900 AND tahun_terbit <= 2100)
Foreign-key constraints:
    "fk_buku_kategori" FOREIGN KEY (id_kategori) REFERENCES kategori_buku(id_kategori) ON UPDATE CASCADE ON DELETE RESTRICT
Referenced by:
    TABLE "riwayat_perawatan_buku" CONSTRAINT "fk_perawatan_buku" FOREIGN KEY (id_buku) REFERENCES buku(id_buku) ON UPDATE CASCADE ON DELETE CASCADE
```

> [!NOTE]
> PostgreSQL secara otomatis menerjemahkan `BETWEEN 1900 AND 2100` menjadi `tahun_terbit >= 1900 AND tahun_terbit <= 2100` pada bagian `Check constraints`. Pastikan keempat blok verifikasi (`Indexes`, `Check constraints`, `Foreign-key constraints`, dan `Referenced by`) seluruhnya tampil dengan penamaan *constraint* eksplisit.

---

## 4. Catatan Pengecekan Asisten (*Common Pitfalls*)

| No | Kesalahan Umum Praktikan | Gejala / Dampak Teknis | Cara Verifikasi & Koreksi Asisten |
| :-: | :--- | :--- | :--- |
| 1 | **Tabel dibuat di database bawaan `postgres`** | Lupa berpindah database setelah `CREATE DATABASE` atau mengetik `USE db_perpustakaan_kampus;` hingga muncul *syntax error*. | Cek hasil `\dt` saat berada di `db_perpustakaan_kampus=#`. Jika muncul `Did not find any relations`, minta praktikan menghapus tabel di `postgres` dan mengeksekusi ulang di database tujuan. |
| 2 | **Kebiasaan sintaks MySQL terbawa** | Penggunaan *backtick* (`` ` ``), `AUTO_INCREMENT`, `DATETIME`, atau kutip ganda (`"..."`) untuk literal teks memicu error kompilasi SQL. | Pastikan identitas memakai `GENERATED ALWAYS AS IDENTITY`, waktu memakai `TIMESTAMPTZ`, dan tidak ada karakter *backtick* di seluruh skrip. |
| 3 | **Penamaan *constraint* tidak eksplisit (*inline*)** | Menulis `PRIMARY KEY` / `UNIQUE` / `CHECK` langsung di baris kolom membuat PostgreSQL memberi nama otomatis (misal `buku_pkey`, `buku_kode_isbn_key`). | Periksa bagian `Indexes`, `Check constraints`, dan `Foreign-key constraints` pada `\d buku`. Seluruh nama wajib berawalan `pk_`, `fk_`, `uq_`, dan `chk_`. |
| 4 | **Urutan pembuatan/penghapusan tabel terbalik** | Menjalankan `CREATE TABLE buku` sebelum `kategori_buku` memicu error `relation "kategori_buku" does not exist`. Saat reset skema, `DROP TABLE kategori_buku` gagal karena masih dirujuk tabel anak. | Ingatkan aturan baku: `CREATE TABLE` dari **Induk → Anak**, sedangkan `DROP TABLE` dari **Anak → Induk** (`riwayat_perawatan_buku` → `buku` → `kategori_buku`). |
| 5 | **Tertukar aksi `ON DELETE RESTRICT` vs `CASCADE`** | Jika `fk_buku_kategori` memakai `CASCADE`, penghapusan kategori akan melenyapkan seluruh koleksi buku dan menggagalkan pengujian proteksi data (`SQLSTATE 23503`) di modul lanjutan. | Cek baris `Foreign-key constraints` (`ON DELETE RESTRICT`) dan `Referenced by` (`ON DELETE CASCADE`) pada output `\d buku`. |
| 6 | **Kolom `email_donatur` dipaksa `NOT NULL`** | Tidak semua buku berasal dari donatur; memaksa `NOT NULL` akan menyebabkan `INSERT` pada modul selanjutnya gagal. | Pastikan kolom `Nullable` pada `email_donatur` dan `sinopsis` di `\d buku` **kosong** (diizinkan `NULL`). Di PostgreSQL, kolom `UNIQUE` yang *nullable* tetap mengizinkan banyak baris bernilai `NULL`. |
| 7 | **Pelanggaran `snake_case` (memakai kutip ganda *CamelCase*)** | Menulis `"JudulBuku"` memaksa seluruh kueri SQL dan *key* array asosiatif PHP PDO pada modul selanjutnya harus peka huruf besar/kecil. | Cek seluruh nama tabel dan kolom pada `\d`; semuanya wajib huruf kecil dengan pemisah garis bawah (`snake_case`). |
| 8 | **Skrip `ALTER TABLE` atau `CREATE INDEX` terlewat** | Kolom `nama_kategori` masih `character varying(80)`, atau indeks `idx_buku_judul` tidak ditemukan saat inspeksi. | Periksa `idx_buku_judul` pada `\d buku` dan pastikan `\d kategori_buku` menampilkan `nama_kategori \| character varying(120)`. |
