# Kunci Jawaban Tugas Praktik Modul 4: Manipulasi Data (DML) & Pengujian Integritas Referensial

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Modern-336791?style=flat&logo=postgresql&logoColor=white)
![Modul](https://img.shields.io/badge/Modul-4%20(DML%20%26%20CRUD)-2563eb?style=flat)
![Edisi](https://img.shields.io/badge/Edisi-Asisten%20Praktikum-16a34a?style=flat)

**Studi Kasus Berkesinambungan:** Sistem Informasi Inventaris & Perpustakaan Kampus  
**Nama Basis Data:** `db_perpustakaan_kampus`  
**Prasyarat Skema:** Melanjutkan tabel dari Modul 3 (`kategori_buku`, `buku`, dan `riwayat_perawatan_buku`)  
**Standar Penulisan:** PostgreSQL Modern (`snake_case`, kutip tunggal `'...'` untuk nilai teks/tanggal, tanpa tanda kutip untuk angka/`BOOLEAN`/`NULL`, tanpa *backtick*).

---

## Daftar Isi

1. [Operasi `INSERT` & Klausa `RETURNING`](#1-operasi-insert--klausa-returning)
2. [Operasi `SELECT` Lanjutan](#2-operasi-select-lanjutan)
3. [Operasi `UPDATE` Presisi & Uji `DELETE` (`RESTRICT` vs `CASCADE`)](#3-operasi-update-presisi--uji-delete-restrict-vs-cascade)
4. [Catatan Pengecekan Asisten (*Common Pitfalls*)](#4-catatan-pengecekan-asisten-common-pitfalls)

---

## 1. Operasi `INSERT` & Klausa `RETURNING`

> [!TIP]
> **Reset Urutan ID (*Sequence*) Sebelum Pengisian Data**  
> Apabila praktikan sebelumnya sempat melakukan percobaan `INSERT` atau mengalami kegagalan kueri sehingga nomor urut otomatis (`GENERATED ALWAYS AS IDENTITY`) bergeser dan tidak dimulai dari `1`, jalankan perintah berikut pada **Query Tool** database `db_perpustakaan_kampus`:
> ```sql
> TRUNCATE TABLE riwayat_perawatan_buku, buku, kategori_buku
> RESTART IDENTITY CASCADE;
> ```

### A. Pengisian Tabel Induk: `kategori_buku`

Kolom `id_kategori` **wajib dilewati** pada daftar kolom `INSERT` karena bertipe `GENERATED ALWAYS AS IDENTITY`. Kategori ke-4 (`AI-04`) sengaja dibiarkan tanpa data buku untuk pengujian `DELETE` pada Bagian 3.

**1. Single-Row Insert (`id_kategori = 1`):**

```sql
INSERT INTO kategori_buku (kode_kategori, nama_kategori, lokasi_rak)
VALUES ('BD-01', 'Basis Data & Sistem Informasi', 'Rak A1 - Lantai 2')
RETURNING id_kategori, kode_kategori, nama_kategori, created_at;
```

*Contoh Output yang Diharapkan:*

```text
 id_kategori | kode_kategori |         nama_kategori         |          created_at
-------------+---------------+-------------------------------+-------------------------------
           1 | BD-01         | Basis Data & Sistem Informasi | 2026-12-10 08:15:10.421812+07
(1 row)
```

**2. Multi-Row Insert (`id_kategori = 2, 3, 4`):**

```sql
INSERT INTO kategori_buku (kode_kategori, nama_kategori, lokasi_rak)
VALUES
    ('PW-02', 'Pemrograman Web & Mobile', 'Rak B1 - Lantai 2'),
    ('JK-03', 'Jaringan Komputer & Keamanan Siber', 'Rak C1 - Lantai 2'),
    ('AI-04', 'Kecerdasan Buatan & Sains Data', 'Rak D1 - Lantai 3')
RETURNING id_kategori, kode_kategori, nama_kategori, created_at;
```

*Contoh Output yang Diharapkan:*

```text
 id_kategori | kode_kategori |           nama_kategori            |          created_at
-------------+---------------+------------------------------------+-------------------------------
           2 | PW-02         | Pemrograman Web & Mobile           | 2026-12-10 08:16:04.119045+07
           3 | JK-03         | Jaringan Komputer & Keamanan Siber | 2026-12-10 08:16:04.119045+07
           4 | AI-04         | Kecerdasan Buatan & Sains Data     | 2026-12-10 08:16:04.119045+07
(3 rows)
```

---

### B. Pengisian Tabel Anak 1: `buku`

Skrip berikut menyisipkan 6 baris buku yang tersebar pada `id_kategori` `1`, `2`, dan `3` (menyisakan `id_kategori = 4` kosong), dengan 3 baris memiliki `email_donatur` bernilai `NULL` (`id_buku = 2, 4, 6`).

```sql
INSERT INTO buku (
    id_kategori, kode_isbn, judul_buku, penulis,
    tahun_terbit, jumlah_eksemplar, harga_satuan,
    status_tersedia, email_donatur, sinopsis
)
VALUES
    (1, '978-602-101-01', 'Arsitektur Basis Data PostgreSQL Modern', 'Rudi Hartono',   2024, 10, 145000.00, TRUE,  'donatur.rudi@kampus.ac.id',   'Panduan arsitektur MVCC, WAL, dan perancangan DDL PostgreSQL.'),
    (1, '978-602-101-02', 'Perancangan Skema & Normalisasi Data',    'Nadia Kusuma',   2019,  6, 110000.00, TRUE,  NULL,                          'Konsep pemodelan ERD hingga bentuk normal ketiga (3NF).'),
    (2, '978-602-201-01', 'Pemrograman Web Modern PHP 8 & PDO',      'Bambang Wijaya', 2025, 14, 135000.00, TRUE,  'bambang.wijaya@alumni.ac.id', 'Implementasi CRUD aman dengan Prepared Statement dan penanganan SQLSTATE.'),
    (2, '978-602-201-02', 'Desain Antarmuka Web Responsif',          'Siti Rahmawati', 2022,  0,  95000.00, FALSE, NULL,                          NULL),
    (3, '978-602-301-01', 'Administrasi Jaringan Linux & Mikrotik',  'Dedi Kurniawan', 2023,  8, 155000.00, TRUE,  'dedi.kurniawan@mitra.id',     'Konfigurasi routing, VLAN, dan manajemen bandwidth kampus.'),
    (3, '978-602-301-02', 'Keamanan Jaringan & Pertahanan Siber',    'Hendra Pratama', 2026,  5, 175000.00, TRUE,  NULL,                          'Strategi audit keamanan jaringan dan mitigasi serangan siber.')
RETURNING id_buku, kode_isbn, judul_buku;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |               judul_buku
---------+----------------+-----------------------------------------
       1 | 978-602-101-01 | Arsitektur Basis Data PostgreSQL Modern
       2 | 978-602-101-02 | Perancangan Skema & Normalisasi Data
       3 | 978-602-201-01 | Pemrograman Web Modern PHP 8 & PDO
       4 | 978-602-201-02 | Desain Antarmuka Web Responsif
       5 | 978-602-301-01 | Administrasi Jaringan Linux & Mikrotik
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber
(6 rows)
```

---

### C. Pengisian Tabel Anak 2: `riwayat_perawatan_buku`

Skrip berikut menyisipkan 3 baris catatan perawatan yang merujuk pada `id_buku = 1` (2 baris) dan `id_buku = 6` (1 baris yang akan diuji hapus pada skenario `ON DELETE CASCADE`).

```sql
INSERT INTO riwayat_perawatan_buku (
    id_buku, tanggal_perbaikan, catatan_tindakan, biaya_perbaikan
)
VALUES
    (1, '2026-02-10', 'Penggantian sampul plastik dan penjilidan ulang punggung buku', 25000.00),
    (1, '2026-03-02', 'Pelabelan ulang kode rak dan pembersihan noda sampul',          12500.00),
    (6, '2026-03-18', 'Perbaikan halaman lepas bab 4 dan laminasi sampul depan',       18000.00)
RETURNING id_perawatan, id_buku, tanggal_perbaikan, catatan_tindakan, biaya_perbaikan;
```

*Contoh Output yang Diharapkan:*

```text
 id_perawatan | id_buku | tanggal_perbaikan |                       catatan_tindakan                        | biaya_perbaikan
--------------+---------+-------------------+---------------------------------------------------------------+-----------------
            1 |       1 | 2026-02-10        | Penggantian sampul plastik dan penjilidan ulang punggung buku |        25000.00
            2 |       1 | 2026-03-02        | Pelabelan ulang kode rak dan pembersihan noda sampul          |        12500.00
            3 |       6 | 2026-03-18        | Perbaikan halaman lepas bab 4 dan laminasi sampul depan       |        18000.00
(3 rows)
```

---

## 2. Operasi `SELECT` Lanjutan

### Kueri 1: Proyeksi Kolom & Pengurutan Harga Tertinggi (`ORDER BY ... DESC`)

```sql
SELECT id_buku, kode_isbn, judul_buku, harga_satuan
FROM buku
ORDER BY harga_satuan DESC;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |               judul_buku                | harga_satuan
---------+----------------+-----------------------------------------+--------------
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber    |    175000.00
       5 | 978-602-301-01 | Administrasi Jaringan Linux & Mikrotik  |    155000.00
       1 | 978-602-101-01 | Arsitektur Basis Data PostgreSQL Modern |    145000.00
       3 | 978-602-201-01 | Pemrograman Web Modern PHP 8 & PDO      |    135000.00
       2 | 978-602-101-02 | Perancangan Skema & Normalisasi Data    |    110000.00
       4 | 978-602-201-02 | Desain Antarmuka Web Responsif          |     95000.00
(6 rows)
```

---

### Kueri 2: Pencarian Pola *Case-Insensitive* (`ILIKE`)

Mencari judul yang mengandung kata `'web'` dengan huruf kecil seluruhnya pada pola pencarian meskipun data di tabel tersimpan sebagai `'Web'`:

```sql
SELECT id_buku, kode_isbn, judul_buku, penulis
FROM buku
WHERE judul_buku ILIKE '%web%';
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |             judul_buku             |    penulis
---------+----------------+------------------------------------+----------------
       3 | 978-602-201-01 | Pemrograman Web Modern PHP 8 & PDO | Bambang Wijaya
       4 | 978-602-201-02 | Desain Antarmuka Web Responsif     | Siti Rahmawati
(2 rows)
```

---

### Kueri 3: Filter Majemuk (`BOOLEAN` & `BETWEEN`)

Menampilkan buku yang tersedia (`status_tersedia = TRUE`) sekaligus terbit pada rentang inklusif `2020` s.d. `2026`:

```sql
SELECT id_buku, kode_isbn, judul_buku, tahun_terbit, status_tersedia
FROM buku
WHERE status_tersedia = TRUE
  AND tahun_terbit BETWEEN 2020 AND 2026
ORDER BY tahun_terbit DESC;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |               judul_buku                | tahun_terbit | status_tersedia
---------+----------------+-----------------------------------------+--------------+-----------------
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber    |         2026 | t
       3 | 978-602-201-01 | Pemrograman Web Modern PHP 8 & PDO      |         2025 | t
       1 | 978-602-101-01 | Arsitektur Basis Data PostgreSQL Modern |         2024 | t
       5 | 978-602-301-01 | Administrasi Jaringan Linux & Mikrotik  |         2023 | t
(4 rows)
```

---

### Kueri 4: Deteksi Kolom Kosong (`IS NULL`)

```sql
SELECT id_buku, kode_isbn, judul_buku, email_donatur
FROM buku
WHERE email_donatur IS NULL;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |              judul_buku              | email_donatur
---------+----------------+--------------------------------------+---------------
       2 | 978-602-101-02 | Perancangan Skema & Normalisasi Data | [null]
       4 | 978-602-201-02 | Desain Antarmuka Web Responsif       | [null]
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber | [null]
(3 rows)
```

> [!NOTE]
> **Mengapa SQL melarang penulisan `WHERE email_donatur = NULL`?**  
> Dalam *Three-Valued Logic* (`TRUE`, `FALSE`, `UNKNOWN`) pada standar SQL, `NULL` bukan merupakan sebuah nilai (bukan `0` dan bukan string kosong `''`), melainkan penanda ketiadaan nilai (*unknown*). Perbandingan kesetaraan terhadap nilai yang tidak diketahui (`NULL = NULL`) selalu menghasilkan `UNKNOWN`—bukan `TRUE`—sehingga klausa `WHERE email_donatur = NULL` tidak memicu error sintaks, tetapi **selalu mengembalikan 0 baris**. Pengecekan ketiadaan nilai wajib menggunakan predikat `IS NULL` atau `IS NOT NULL`.

---

### Kueri 5: Mengambil 3 Buku Termahal (`LIMIT` & `OFFSET`)

```sql
SELECT id_buku, kode_isbn, judul_buku, harga_satuan
FROM buku
ORDER BY harga_satuan DESC
LIMIT 3 OFFSET 0;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |               judul_buku                | harga_satuan
---------+----------------+-----------------------------------------+--------------
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber    |    175000.00
       5 | 978-602-301-01 | Administrasi Jaringan Linux & Mikrotik  |    155000.00
       1 | 978-602-101-01 | Arsitektur Basis Data PostgreSQL Modern |    145000.00
(3 rows)
```

---

## 3. Operasi `UPDATE` Presisi & Uji `DELETE` (`RESTRICT` vs `CASCADE`)

### A. Operasi `UPDATE` Presisi (*Golden Rule Primary Key*)

Mengubah `jumlah_eksemplar` dan melengkapi `email_donatur` pada tepat satu baris (`id_buku = 4`) menggunakan *Primary Key* pada klausa `WHERE`, diakhiri dengan `RETURNING`:

```sql
UPDATE buku
SET
    jumlah_eksemplar = 7,
    email_donatur    = 'siti.rahmawati@donatur.ac.id'
WHERE id_buku = 4
RETURNING id_buku, judul_buku, jumlah_eksemplar, email_donatur;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |           judul_buku           | jumlah_eksemplar |        email_donatur
---------+--------------------------------+------------------+------------------------------
       4 | Desain Antarmuka Web Responsif |                7 | siti.rahmawati@donatur.ac.id
(1 row)
```

---

### B. Pengujian `DELETE` & Integritas Referensial (3 Skenario Berurutan)

#### Uji 4A (`ON DELETE RESTRICT`) — Menghapus Kategori yang Masih Memiliki Buku

```sql
DELETE FROM kategori_buku
WHERE id_kategori = 1;
```

*Respons PostgreSQL yang Diharapkan (**WAJIB GAGAL / DITOLAK**):*

```text
ERROR:  update or delete on table "kategori_buku" violates foreign key constraint "fk_buku_kategori" on table "buku"
DETAIL:  Key (id_kategori)=(1) is still referenced from table "buku".
SQL state: 23503
```

> [!IMPORTANT]
> **Penjelasan Respons PostgreSQL:**  
> PostgreSQL menghentikan operasi penghapusan seketika karena baris `id_kategori = 1` masih dirujuk oleh 2 baris pada tabel anak `buku` (`id_buku = 1` dan `id_buku = 2`). Aturan `ON DELETE RESTRICT` pada `fk_buku_kategori` mencegah terjadinya *orphan records* dan mengembalikan kode standar **`SQLSTATE 23503`** (*foreign key violation*).

---

#### Uji 4B (`ON DELETE CASCADE`) — Menghapus Buku yang Memiliki Riwayat Perawatan

**1. Perintah Hapus pada Tabel `buku` (`id_buku = 6`):**

```sql
DELETE FROM buku
WHERE id_buku = 6
RETURNING id_buku, kode_isbn, judul_buku;
```

*Output yang Diharapkan:*

```text
 id_buku |   kode_isbn    |              judul_buku
---------+----------------+--------------------------------------
       6 | 978-602-301-02 | Keamanan Jaringan & Pertahanan Siber
(1 row)
```

**2. Kueri `SELECT` Pembuktian Efek `CASCADE` pada `riwayat_perawatan_buku`:**

```sql
SELECT id_perawatan, id_buku, tanggal_perbaikan, catatan_tindakan, biaya_perbaikan
FROM riwayat_perawatan_buku
ORDER BY id_perawatan ASC;
```

*Output yang Diharapkan:*

```text
 id_perawatan | id_buku | tanggal_perbaikan |                       catatan_tindakan                        | biaya_perbaikan
--------------+---------+-------------------+---------------------------------------------------------------+-----------------
            1 |       1 | 2026-02-10        | Penggantian sampul plastik dan penjilidan ulang punggung buku |        25000.00
            2 |       1 | 2026-03-02        | Pelabelan ulang kode rak dan pembersihan noda sampul          |        12500.00
(2 rows)
```

> [!NOTE]
> Baris `id_perawatan = 3` (yang sebelumnya merujuk ke `id_buku = 6`) **ikut terhapus secara otomatis** tanpa perintah `DELETE` terpisah karena relasi `fk_perawatan_buku` menggunakan aturan `ON DELETE CASCADE`, sementara riwayat milik `id_buku = 1` tetap aman tidak tersentuh.

---

#### Uji 4C (Hapus Induk Kosong) — Menghapus Kategori ke-4 Tanpa Buku

```sql
DELETE FROM kategori_buku
WHERE id_kategori = 4
RETURNING id_kategori, kode_kategori, nama_kategori;
```

*Output yang Diharapkan:*

```text
 id_kategori | kode_kategori |         nama_kategori
-------------+---------------+--------------------------------
           4 | AI-04         | Kecerdasan Buatan & Sains Data
(1 row)
```

Penghapusan diizinkan dan berhasil mengembalikan baris yang dihapus karena tidak ada satu pun baris pada tabel `buku` yang merujuk pada `id_kategori = 4`.

---

## 4. Catatan Pengecekan Asisten (*Common Pitfalls*)

| No | Kesalahan Umum Mahasiswa | Gejala / Dampak Teknis | Cara Verifikasi & Koreksi Asisten |
| --- | --- | --- | --- |
| 1 | **Menyertakan kolom `id_kategori` / `id_buku` pada `INSERT`** | Muncul error: `cannot insert a non-DEFAULT value into column "id_buku"` karena kolom didefinisikan `GENERATED ALWAYS AS IDENTITY`. | Minta mahasiswa menghapus kolom PK dari daftar kolom `INSERT` dan daftar `VALUES`; biarkan *sequence* PostgreSQL mengisinya otomatis. |
| 2 | **Menulis `WHERE email_donatur = NULL`** | Kueri berjalan tanpa error, tetapi menghasilkan **0 baris** meskipun ada baris yang kolom emailnya kosong. | Jelaskan konsep *Three-Valued Logic* (`NULL = NULL` bernilai `UNKNOWN`) dan pastikan kueri diubah menjadi `WHERE email_donatur IS NULL`. |
| 3 | **Mengapit `NULL`, `TRUE`, atau angka dengan kutip tunggal** | Menulis `'NULL'` menyimpan teks literal `"NULL"` sehingga tidak terdeteksi oleh `IS NULL`. Menulis `'145000'` atau `'TRUE'` melanggar standar penulisan tipe data. | Periksa hasil `SELECT * FROM buku;` di *Data Output* pgAdmin 4—nilai `NULL` asli tampil bertanda miring **`[null]`**, bukan teks polos `NULL`. |
| 4 | **Lupa klausa `WHERE` saat `UPDATE` atau `DELETE`** | Pada `UPDATE buku SET email_donatur = '...'` tanpa `WHERE`, PostgreSQL menolak dengan `duplicate key value violates unique constraint "uq_buku_email_donatur"`. Pada `DELETE` tanpa `WHERE`, seluruh isi tabel lenyap. | Tekankan *Golden Rule*: setiap `UPDATE`/`DELETE` presisi wajib mengunci satu baris dengan `WHERE id_buku = ...`. Jika data terlanjur rusak, jalankan `TRUNCATE ... RESTART IDENTITY CASCADE` dan isi ulang. |
| 5 | **Memakai `LIKE` alih-alih `ILIKE` untuk pola huruf kecil** | `WHERE judul_buku LIKE '%web%'` menghasilkan **0 baris** karena `LIKE` di PostgreSQL bersifat *case-sensitive* (tidak cocok dengan `'Web'`). | Arahkan mahasiswa menggunakan operator khas PostgreSQL `ILIKE` agar pencarian *case-insensitive* berjalan akurat. |
| 6 | **Seluruh 4 kategori terlanjur diisi buku** | Uji 4C (Hapus Induk Kosong pada `id_kategori = 4`) gagal karena ditolak oleh `ON DELETE RESTRICT`. | Cek sebaran `id_kategori` dengan `SELECT id_kategori, COUNT(*) FROM buku GROUP BY id_kategori;`. Pastikan `id_kategori = 4` memang kosong sebelum Uji 4C dijalankan. |
| 7 | **Salah urutan `INSERT` (mengisi `buku` sebelum `kategori_buku`)** | Muncul error `violates foreign key constraint "fk_buku_kategori"` (`SQLSTATE 23503`) karena `id_kategori` tujuan belum ada di tabel induk. | Pastikan pengisian selalu urut dari Tabel Induk ke Tabel Anak (`kategori_buku` → `buku` → `riwayat_perawatan_buku`). |
| 8 | **Urutan ID melompat setelah mengulang `INSERT` yang gagal** | Mahasiswa bingung mengapa `id_buku` tiba-tiba mulai dari `7` atau `13` meskipun baru ada 6 baris. | Jelaskan bahwa *sequence* PostgreSQL tidak mundur saat transaksi gagal atau saat memakai `DELETE`. Arahkan memakai `TRUNCATE TABLE ... RESTART IDENTITY CASCADE` untuk mereset ID kembali ke `1`. |
