# Kunci Jawaban Tugas Praktik Modul 5: PostgreSQL Lanjutan (`JOIN`, Agregasi, Transaksi) & Integrasi PHP Dasar (`Read Data`)

**Studi Kasus Berkesinambungan:** Sistem Informasi Inventaris & Perpustakaan Kampus  
**Nama Basis Data:** `db_perpustakaan_kampus`  
**Direktori Proyek Web:** `C:\laragon\www\si_perpustakaan\`  
**Prasyarat Skema & Data:** Melanjutkan hasil Modul 3–4 (`kategori_buku`, `buku`, dan `riwayat_perawatan_buku`)  
**Standar Penulisan:** PostgreSQL Modern & PHP 8.x PDO (`snake_case`, kutip tunggal `'...'` untuk literal SQL, *Prepared Statements* tanpa *string concatenation*, serta `htmlspecialchars()` untuk pencegahan XSS).

## Daftar Isi

1. [Kueri SQL Lanjutan (`JOIN` & Agregasi)](#1-kueri-sql-lanjutan-join--agregasi)
2. [Simulasi Pengendalian Transaksi TCL (`BEGIN`, `ROLLBACK`, `COMMIT`)](#2-simulasi-pengendalian-transaksi-tcl-begin-rollback-commit)
3. [Kode Sumber PHP Lengkap (`koneksi.php` & `index.php`)](#3-kode-sumber-php-lengkap-koneksiphp--indexphp)
4. [Catatan Pengecekan Asisten (*Common Pitfalls*)](#4-catatan-pengecekan-asisten-common-pitfalls)

---

## 1. Kueri SQL Lanjutan (`JOIN` & Agregasi)

Seluruh kueri berikut dijalankan melalui **Query Tool** pada database **`db_perpustakaan_kampus`**, melanjutkan kondisi akhir data dari Modul 4 (`kategori_buku` berisi `id_kategori` 1, 2, 3; `buku` berisi `id_buku` 1–5; dan `riwayat_perawatan_buku` berisi `id_perawatan` 1–2).

### A. Persiapan Data Penguji `JOIN` (Kategori Baru Tanpa Buku)

Pada Modul 4 (Uji 4C), kategori kosong ke-4 telah dihapus. Tambahkan kembali satu kategori baru tanpa buku agar perbedaan hasil `INNER JOIN` dan `LEFT JOIN` terlihat nyata:

```sql
INSERT INTO kategori_buku (kode_kategori, nama_kategori, lokasi_rak)
VALUES ('SI-05', 'Sistem Cerdas & Robotika', 'Rak E1 - Lantai 3')
RETURNING id_kategori, kode_kategori, nama_kategori, lokasi_rak, created_at;
```

*Contoh Output yang Diharapkan (urutan `id_kategori` melanjutkan sequence ke `5`):*

```text
 id_kategori | kode_kategori |       nama_kategori        |    lokasi_rak     |          created_at
-------------+---------------+----------------------------+-------------------+-------------------------------
           5 | SI-05         | Sistem Cerdas & Robotika   | Rak E1 - Lantai 3 | 2026-12-24 22:10:15.204118+07
(1 row)
```

### B. Kueri `INNER JOIN` (Daftar Buku & Informasi Kategori)

Menggabungkan tabel anak `buku` (alias `b`) dengan tabel induk `kategori_buku` (alias `k`) menggunakan kunci penghubung `b.id_kategori = k.id_kategori`. Kategori `SI-05` (`id_kategori = 5`) **tidak tampil** karena belum memiliki pasangan baris di tabel `buku`:

```sql
SELECT
    b.id_buku,
    b.kode_isbn,
    b.judul_buku,
    b.penulis,
    b.tahun_terbit,
    b.jumlah_eksemplar,
    b.harga_satuan,
    b.status_tersedia,
    k.kode_kategori,
    k.nama_kategori,
    k.lokasi_rak
FROM buku b
INNER JOIN kategori_buku k ON b.id_kategori = k.id_kategori
ORDER BY k.kode_kategori ASC, b.judul_buku ASC;
```

*Contoh Output yang Diharapkan (5 baris buku aktif):*

```text
 id_buku |   kode_isbn    |               judul_buku                |    penulis     | tahun_terbit | jumlah_eksemplar | harga_satuan | status_tersedia | kode_kategori |           nama_kategori            |    lokasi_rak
---------+----------------+-----------------------------------------+----------------+--------------+------------------+--------------+-----------------+---------------+------------------------------------+-------------------
       1 | 978-602-101-01 | Arsitektur Basis Data PostgreSQL Modern | Rudi Hartono   |         2024 |               10 |    145000.00 | t               | BD-01         | Basis Data & Sistem Informasi      | Rak A1 - Lantai 2
       2 | 978-602-101-02 | Perancangan Skema & Normalisasi Data    | Nadia Kusuma   |         2019 |                6 |    110000.00 | t               | BD-01         | Basis Data & Sistem Informasi      | Rak A1 - Lantai 2
       5 | 978-602-301-01 | Administrasi Jaringan Linux & Mikrotik  | Dedi Kurniawan |         2023 |                8 |    155000.00 | t               | JK-03         | Jaringan Komputer & Keamanan Siber | Rak C1 - Lantai 2
       4 | 978-602-201-02 | Desain Antarmuka Web Responsif          | Siti Rahmawati |         2022 |                7 |     95000.00 | f               | PW-02         | Pemrograman Web & Mobile           | Rak B1 - Lantai 2
       3 | 978-602-201-01 | Pemrograman Web Modern PHP 8 & PDO      | Bambang Wijaya |         2025 |               14 |    135000.00 | t               | PW-02         | Pemrograman Web & Mobile           | Rak B1 - Lantai 2
(5 rows)
```

### C. Kueri `LEFT JOIN` & Agregasi (Rekapitulasi Statistik per Kategori)

Menggabungkan tabel induk `kategori_buku` (sisi kiri) ke tabel anak `buku` (sisi kanan) agar seluruh kategori tetap ditampilkan termasuk yang belum memiliki buku, disertai fungsi agregasi `COUNT`, `SUM`, `AVG`, dan `COALESCE`:

```sql
SELECT
    k.id_kategori,
    k.kode_kategori,
    k.nama_kategori,
    k.lokasi_rak,
    COUNT(b.id_buku) AS jumlah_judul_buku,
    COALESCE(SUM(b.jumlah_eksemplar), 0) AS total_eksemplar,
    COALESCE(ROUND(AVG(b.harga_satuan), 2), 0.00) AS rata_rata_harga
FROM kategori_buku k
LEFT JOIN buku b ON k.id_kategori = b.id_kategori
GROUP BY
    k.id_kategori,
    k.kode_kategori,
    k.nama_kategori,
    k.lokasi_rak
ORDER BY jumlah_judul_buku DESC, k.kode_kategori ASC;
```

*Contoh Output yang Diharapkan (`SI-05` tetap muncul dengan nilai `0` dan `0.00`):*

```text
 id_kategori | kode_kategori |           nama_kategori            |    lokasi_rak     | jumlah_judul_buku | total_eksemplar | rata_rata_harga
-------------+---------------+------------------------------------+-------------------+-------------------+-----------------+-----------------
           1 | BD-01         | Basis Data & Sistem Informasi      | Rak A1 - Lantai 2 |                 2 |              16 |       127500.00
           2 | PW-02         | Pemrograman Web & Mobile           | Rak B1 - Lantai 2 |                 2 |              21 |       115000.00
           3 | JK-03         | Jaringan Komputer & Keamanan Siber | Rak C1 - Lantai 2 |                 1 |               8 |       155000.00
           5 | SI-05         | Sistem Cerdas & Robotika           | Rak E1 - Lantai 3 |                 0 |               0 |            0.00
(4 rows)
```

> [!IMPORTANT]
> **Aturan Ketat ANSI SQL `GROUP BY` di PostgreSQL**
>
> PostgreSQL menerapkan standar ANSI/ISO SQL secara ketat. Setiap kolom non-agregasi yang ditampilkan pada klausa `SELECT` (`k.id_kategori`, `k.kode_kategori`, `k.nama_kategori`, `k.lokasi_rak`) **wajib dicantumkan secara eksplisit di dalam klausa `GROUP BY`**. Selain itu, wajib menggunakan `COUNT(b.id_buku)` (bukan `COUNT(*)`) agar kategori kosong yang bernilai `NULL` pada sisi `b` dihitung sebagai `0`, bukan `1`.

---

## 2. Simulasi Pengendalian Transaksi TCL (`BEGIN`, `ROLLBACK`, `COMMIT`)

Secara bawaan, setiap perintah SQL berjalan dalam mode *autocommit*. Blok transaksi (`BEGIN ... ROLLBACK/COMMIT`) memastikan rangkaian operasi bersifat atomik (*all-or-nothing*).

### A. Skenario A — Pembatalan Transaksi (`BEGIN` → `UPDATE` → `ROLLBACK`)

Jalankan perintah berikut secara berurutan pada satu tab **Query Tool** yang sama:

```sql
-- 1. Membuka blok transaksi (perubahan bersifat sementara di sesi ini)
BEGIN;

-- 2. Simulasi kesalahan fatal: UPDATE harga seluruh buku tanpa WHERE
UPDATE buku
SET harga_satuan = 0.00;

-- 3. Verifikasi sementara di dalam transaksi (seluruh harga terlihat 0.00)
SELECT id_buku, judul_buku, harga_satuan
FROM buku
ORDER BY id_buku ASC;

-- 4. Membatalkan seluruh perubahan dalam blok transaksi
ROLLBACK;

-- 5. Verifikasi akhir pasca-ROLLBACK (seluruh harga kembali ke nilai semula)
SELECT id_buku, judul_buku, harga_satuan
FROM buku
ORDER BY id_buku ASC;
```

*Contoh Output Langkah 3 (Sebelum `ROLLBACK`):*

```text
 id_buku |               judul_buku                | harga_satuan
---------+-----------------------------------------+--------------
       1 | Arsitektur Basis Data PostgreSQL Modern |         0.00
       2 | Perancangan Skema & Normalisasi Data    |         0.00
       3 | Pemrograman Web Modern PHP 8 & PDO      |         0.00
       4 | Desain Antarmuka Web Responsif          |         0.00
       5 | Administrasi Jaringan Linux & Mikrotik  |         0.00
(5 rows)
```

*Contoh Output Langkah 5 (Setelah `ROLLBACK`):*

```text
 id_buku |               judul_buku                | harga_satuan
---------+-----------------------------------------+--------------
       1 | Arsitektur Basis Data PostgreSQL Modern |    145000.00
       2 | Perancangan Skema & Normalisasi Data    |    110000.00
       3 | Pemrograman Web Modern PHP 8 & PDO      |    135000.00
       4 | Desain Antarmuka Web Responsif          |     95000.00
       5 | Administrasi Jaringan Linux & Mikrotik  |    155000.00
(5 rows)
```

### B. Skenario B — Pengesahan Atomik (`BEGIN` → `INSERT` + `UPDATE` → `COMMIT`)

Skenario bisnis: buku `id_buku = 5` (*Administrasi Jaringan Linux & Mikrotik*) masuk proses perawatan sehingga pencatatan ke `riwayat_perawatan_buku` dan perubahan status ketersediaan buku menjadi `FALSE` harus berhasil bersama-sama dalam satu transaksi atomik:

```sql
-- 1. Membuka blok transaksi atomik
BEGIN;

-- 2. Menyisipkan catatan perawatan baru untuk id_buku = 5
INSERT INTO riwayat_perawatan_buku (
    id_buku, tanggal_perbaikan, catatan_tindakan, biaya_perbaikan
)
VALUES (
    5, CURRENT_DATE, 'Perbaikan jilid punggung buku dan penggantian label barcode', 20000.00
)
RETURNING id_perawatan, id_buku, tanggal_perbaikan, biaya_perbaikan;

-- 3. Mengubah status_tersedia buku terkait menjadi FALSE selama proses perawatan
UPDATE buku
SET status_tersedia = FALSE
WHERE id_buku = 5
RETURNING id_buku, judul_buku, status_tersedia;

-- 4. Mengesahkan kedua perubahan secara permanen ke disk melalui WAL
COMMIT;
```

*Kueri Verifikasi Pasca-`COMMIT`:*

```sql
SELECT
    b.id_buku,
    b.judul_buku,
    b.status_tersedia,
    r.id_perawatan,
    r.tanggal_perbaikan,
    r.catatan_tindakan,
    r.biaya_perbaikan
FROM buku b
INNER JOIN riwayat_perawatan_buku r ON b.id_buku = r.id_buku
WHERE b.id_buku = 5;
```

*Contoh Output yang Diharapkan:*

```text
 id_buku |               judul_buku               | status_tersedia | id_perawatan | tanggal_perbaikan |                       catatan_tindakan                       | biaya_perbaikan
---------+----------------------------------------+-----------------+--------------+-------------------+--------------------------------------------------------------+-----------------
       5 | Administrasi Jaringan Linux & Mikrotik | f               |            4 | 2026-12-24        | Perbaikan jilid punggung buku dan penggantian label barcode  |        20000.00
(1 row)
```

---

## 3. Kode Sumber PHP Lengkap (`koneksi.php` & `index.php`)

Buat folder proyek pada direktori web Laragon di **`C:\laragon\www\si_perpustakaan\`**, lalu simpan kedua file berikut di dalamnya. Setelah servis **Apache** dan **PostgreSQL** berjalan di Laragon, akses melalui browser pada alamat `http://localhost/si_perpustakaan/`.

### A. File `koneksi.php`

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\koneksi.php
 * DESKRIPSI : Konfigurasi Koneksi PDO PostgreSQL untuk SI Perpustakaan Kampus
 * ============================================================================
 */

$db_host = 'localhost';
$db_port = '5432';
$db_name = 'db_perpustakaan_kampus';
$db_user = 'postgres';
$db_pass = 'postgres'; // Sesuaikan jika kata sandi superuser PostgreSQL berbeda

$dsn = "pgsql:host={$db_host};port={$db_port};dbname={$db_name}";

$options = [
    // 1. Memaksa PDO melempar PDOException yang jelas saat terjadi error SQL/koneksi
    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
    // 2. Mengatur format hasil fetch bawaan menjadi Associative Array
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    // 3. Menonaktifkan emulasi agar Prepared Statement dikompilasi asli oleh PostgreSQL
    PDO::ATTR_EMULATE_PREPARES   => false,
];

try {
    $pdo = new PDO($dsn, $db_user, $db_pass, $options);
} catch (PDOException $e) {
    die("
        <div style='font-family: Arial, sans-serif; padding: 20px; border: 2px solid #dc2626;
                    background: #fef2f2; color: #991b1b; border-radius: 8px; max-width: 720px; margin: 40px auto;'>
            <h3 style='margin-top: 0;'>Koneksi ke Basis Data PostgreSQL Gagal!</h3>
            <p>Pastikan servis <strong>PostgreSQL</strong> di Laragon berjalan pada port <strong>5432</strong>
               dan database <code>db_perpustakaan_kampus</code> sudah dibuat.</p>
            <p><strong>Detail Error:</strong> " . htmlspecialchars($e->getMessage(), ENT_QUOTES, 'UTF-8') . "</p>
        </div>
    ");
}
```

### B. File `index.php`

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\index.php
 * DESKRIPSI : Dashboard Read Data (LEFT JOIN Agregasi + INNER JOIN Filter Aman)
 *             Sistem Informasi Inventaris & Perpustakaan Kampus
 * ============================================================================
 */

require_once 'koneksi.php';

// ----------------------------------------------------------------------------
// 1. KUERI TABEL 1: Rekapitulasi Statistik per Kategori (LEFT JOIN + GROUP BY)
// ----------------------------------------------------------------------------
$sql_statistik = "
    SELECT
        k.id_kategori,
        k.kode_kategori,
        k.nama_kategori,
        k.lokasi_rak,
        COUNT(b.id_buku) AS jumlah_judul_buku,
        COALESCE(SUM(b.jumlah_eksemplar), 0) AS total_eksemplar,
        COALESCE(ROUND(AVG(b.harga_satuan), 2), 0.00) AS rata_rata_harga
    FROM kategori_buku k
    LEFT JOIN buku b ON k.id_kategori = b.id_kategori
    GROUP BY
        k.id_kategori,
        k.kode_kategori,
        k.nama_kategori,
        k.lokasi_rak
    ORDER BY jumlah_judul_buku DESC, k.kode_kategori ASC
";
$statistik_kategori = $pdo->query($sql_statistik)->fetchAll();

// ----------------------------------------------------------------------------
// 2. KUERI DROPDOWN FILTER: Daftar Kategori Buku Terurut Abjad
// ----------------------------------------------------------------------------
$sql_dropdown = "
    SELECT id_kategori, kode_kategori, nama_kategori
    FROM kategori_buku
    ORDER BY nama_kategori ASC
";
$daftar_kategori = $pdo->query($sql_dropdown)->fetchAll();

// ----------------------------------------------------------------------------
// 3. MENANGKAP PARAMETER PENCARIAN & FILTER ($_GET) SECARA AMAN
// ----------------------------------------------------------------------------
$keyword     = trim($_GET['keyword'] ?? '');
$id_kategori = isset($_GET['id_kategori']) && $_GET['id_kategori'] !== ''
    ? (int) $_GET['id_kategori']
    : 0;

// ----------------------------------------------------------------------------
// 4. KUERI TABEL 2: Daftar Buku Dinamis (WHERE 1=1 + Prepared Statement)
// ----------------------------------------------------------------------------
$sql_buku = "
    SELECT
        b.id_buku,
        b.kode_isbn,
        b.judul_buku,
        b.penulis,
        b.tahun_terbit,
        b.jumlah_eksemplar,
        b.harga_satuan,
        b.status_tersedia,
        b.email_donatur,
        k.kode_kategori,
        k.nama_kategori,
        k.lokasi_rak
    FROM buku b
    INNER JOIN kategori_buku k ON b.id_kategori = k.id_kategori
    WHERE 1=1
";

$params = [];

// Filter kata kunci pencarian (judul, ISBN, atau penulis) dengan ILIKE :keyword
// CONCAT_WS digunakan agar placeholder :keyword muncul tepat 1 kali (aman untuk ATTR_EMULATE_PREPARES => false)
if ($keyword !== '') {
    $sql_buku .= " AND CONCAT_WS(' ', b.judul_buku, b.kode_isbn, b.penulis) ILIKE :keyword";
    $params[':keyword'] = '%' . $keyword . '%';
}

// Filter berdasarkan kategori terpilih
if ($id_kategori > 0) {
    $sql_buku .= " AND b.id_kategori = :id_kategori";
    $params[':id_kategori'] = $id_kategori;
}

$sql_buku .= " ORDER BY b.id_buku ASC";

$stmt_buku = $pdo->prepare($sql_buku);
$stmt_buku->execute($params);
$daftar_buku = $stmt_buku->fetchAll();
?>
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sistem Informasi Inventaris &amp; Perpustakaan Kampus</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f1f5f9; color: #1e293b; margin: 0; padding: 24px; }
        .container { max-width: 1200px; margin: 0 auto; }
        .card { background: #ffffff; padding: 22px 26px; border-radius: 8px; box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06); margin-bottom: 24px; }
        h1 { margin: 0 0 6px 0; font-size: 24px; color: #0f172a; }
        h2 { margin: 0 0 14px 0; font-size: 18px; color: #0f172a; border-bottom: 2px solid #e2e8f0; padding-bottom: 8px; }
        .subtitle { margin: 0 0 16px 0; color: #475569; font-size: 14px; }
        .toolbar { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 16px; }
        .filter-form { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
        input[type="text"], select { padding: 8px 12px; border: 1px solid #cbd5e1; border-radius: 4px; font-size: 14px; }
        input[type="text"] { width: 280px; }
        .btn { padding: 8px 14px; border: none; border-radius: 4px; font-size: 13px; font-weight: 600; cursor: pointer; text-decoration: none; display: inline-block; }
        .btn-primary { background-color: #2563eb; color: #ffffff; }
        .btn-success { background-color: #16a34a; color: #ffffff; }
        .btn-warning { background-color: #d97706; color: #ffffff; }
        .btn-danger  { background-color: #dc2626; color: #ffffff; }
        .btn-muted   { background-color: #64748b; color: #ffffff; }
        .btn-sm      { padding: 5px 10px; font-size: 12px; }
        table { width: 100%; border-collapse: collapse; font-size: 14px; }
        th, td { border: 1px solid #cbd5e1; padding: 10px 12px; text-align: left; vertical-align: middle; }
        th { background-color: #f8fafc; color: #334155; font-weight: 600; }
        tr:hover { background-color: #f8fafc; }
        .text-right { text-align: right; }
        .text-center { text-align: center; }
        .badge { padding: 4px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; display: inline-block; }
        .badge-ok { background-color: #dcfce7; color: #166534; }
        .badge-no { background-color: #fee2e2; color: #991b1b; }
        .text-null { color: #94a3b8; font-style: italic; }
        .empty-state { text-align: center; padding: 24px; color: #64748b; }
    </style>
</head>
<body>

<div class="container">
    <div class="card">
        <h1>Sistem Informasi Inventaris &amp; Perpustakaan Kampus</h1>
        <p class="subtitle">Integrasi PostgreSQL Lanjutan (<code>LEFT JOIN</code>, <code>INNER JOIN</code>, Agregasi) &amp; PHP 8.x PDO (Read Data)</p>
    </div>

    <!-- =================================================================== -->
    <!-- TABEL 1: Rekapitulasi Statistik per Kategori (LEFT JOIN + GROUP BY) -->
    <!-- =================================================================== -->
    <div class="card">
        <h2>1. Rekapitulasi Statistik Koleksi per Kategori</h2>
        <table>
            <thead>
                <tr>
                    <th class="text-center" style="width: 50px;">No</th>
                    <th>Kode</th>
                    <th>Nama Kategori</th>
                    <th>Lokasi Rak</th>
                    <th class="text-center">Jumlah Judul</th>
                    <th class="text-center">Total Eksemplar</th>
                    <th class="text-right">Rata-rata Harga (Rp)</th>
                    <th class="text-center">Aksi (Modul 6)</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($statistik_kategori)): ?>
                    <tr>
                        <td colspan="8" class="empty-state">Belum ada data kategori buku di basis data.</td>
                    </tr>
                <?php else: ?>
                    <?php foreach ($statistik_kategori as $idx => $kat): ?>
                        <tr>
                            <td class="text-center"><?= $idx + 1 ?></td>
                            <td><strong><?= htmlspecialchars($kat['kode_kategori'], ENT_QUOTES, 'UTF-8') ?></strong></td>
                            <td><?= htmlspecialchars($kat['nama_kategori'], ENT_QUOTES, 'UTF-8') ?></td>
                            <td><?= htmlspecialchars($kat['lokasi_rak'], ENT_QUOTES, 'UTF-8') ?></td>
                            <td class="text-center"><?= (int) $kat['jumlah_judul_buku'] ?> Judul</td>
                            <td class="text-center"><?= (int) $kat['total_eksemplar'] ?> Eks</td>
                            <td class="text-right">Rp <?= number_format((float) $kat['rata_rata_harga'], 2, ',', '.') ?></td>
                            <td class="text-center">
                                <a href="hapus.php?tipe=kategori&amp;id=<?= (int) $kat['id_kategori'] ?>"
                                   class="btn btn-danger btn-sm"
                                   onclick="return confirm('Hapus kategori ini? (Dilindungi ON DELETE RESTRICT jika masih memiliki buku)');">
                                    Hapus Kategori
                                </a>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>

    <!-- =================================================================== -->
    <!-- TABEL 2: Daftar Buku & Form Pencarian / Filter Aman ($_GET + PDO)   -->
    <!-- =================================================================== -->
    <div class="card">
        <h2>2. Daftar Koleksi Buku Perpustakaan</h2>

        <div class="toolbar">
            <form method="GET" action="index.php" class="filter-form">
                <input type="text"
                       name="keyword"
                       value="<?= htmlspecialchars($keyword, ENT_QUOTES, 'UTF-8') ?>"
                       placeholder="Cari judul, ISBN, atau penulis...">

                <select name="id_kategori">
                    <option value="">-- Semua Kategori --</option>
                    <?php foreach ($daftar_kategori as $kat_opt): ?>
                        <option value="<?= (int) $kat_opt['id_kategori'] ?>"
                            <?= ($id_kategori === (int) $kat_opt['id_kategori']) ? 'selected' : '' ?>>
                            <?= htmlspecialchars($kat_opt['kode_kategori'] . ' - ' . $kat_opt['nama_kategori'], ENT_QUOTES, 'UTF-8') ?>
                        </option>
                    <?php endforeach; ?>
                </select>

                <button type="submit" class="btn btn-primary">Filter Data</button>
                <a href="index.php" class="btn btn-muted">Reset</a>
            </form>

            <!-- Tombol Placeholder Menuju Modul 6 (CREATE) -->
            <a href="tambah.php" class="btn btn-success">+ Tambah Buku Baru</a>
        </div>

        <table>
            <thead>
                <tr>
                    <th class="text-center" style="width: 45px;">ID</th>
                    <th>ISBN</th>
                    <th>Judul Buku &amp; Penulis</th>
                    <th>Kategori &amp; Rak</th>
                    <th class="text-center">Tahun</th>
                    <th class="text-center">Stok</th>
                    <th class="text-right">Harga Satuan</th>
                    <th class="text-center">Status</th>
                    <th>Email Donatur</th>
                    <th class="text-center" style="width: 130px;">Aksi (Modul 6)</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($daftar_buku)): ?>
                    <tr>
                        <td colspan="10" class="empty-state">
                            Tidak ada data buku yang cocok dengan kriteria pencarian Anda.
                        </td>
                    </tr>
                <?php else: ?>
                    <?php foreach ($daftar_buku as $buku): ?>
                        <tr>
                            <td class="text-center"><?= (int) $buku['id_buku'] ?></td>
                            <td><code><?= htmlspecialchars($buku['kode_isbn'], ENT_QUOTES, 'UTF-8') ?></code></td>
                            <td>
                                <strong><?= htmlspecialchars($buku['judul_buku'], ENT_QUOTES, 'UTF-8') ?></strong><br>
                                <small style="color: #64748b;">Penulis: <?= htmlspecialchars($buku['penulis'], ENT_QUOTES, 'UTF-8') ?></small>
                            </td>
                            <td>
                                <?= htmlspecialchars($buku['nama_kategori'], ENT_QUOTES, 'UTF-8') ?><br>
                                <small style="color: #64748b;"><?= htmlspecialchars($buku['lokasi_rak'], ENT_QUOTES, 'UTF-8') ?></small>
                            </td>
                            <td class="text-center"><?= (int) $buku['tahun_terbit'] ?></td>
                            <td class="text-center"><?= (int) $buku['jumlah_eksemplar'] ?></td>
                            <td class="text-right">Rp <?= number_format((float) $buku['harga_satuan'], 2, ',', '.') ?></td>
                            <td class="text-center">
                                <?php if ($buku['status_tersedia']): ?>
                                    <span class="badge badge-ok">Tersedia</span>
                                <?php else: ?>
                                    <span class="badge badge-no">Tidak Tersedia</span>
                                <?php endif; ?>
                            </td>
                            <td>
                                <?php if ($buku['email_donatur'] !== null && $buku['email_donatur'] !== ''): ?>
                                    <?= htmlspecialchars($buku['email_donatur'], ENT_QUOTES, 'UTF-8') ?>
                                <?php else: ?>
                                    <span class="text-null">Belum diisi</span>
                                <?php endif; ?>
                            </td>
                            <td class="text-center">
                                <!-- Tautan Placeholder Menuju Modul 6 (UPDATE & DELETE) -->
                                <a href="edit.php?id=<?= (int) $buku['id_buku'] ?>" class="btn btn-warning btn-sm">Edit</a>
                                <a href="hapus.php?id=<?= (int) $buku['id_buku'] ?>"
                                   class="btn btn-danger btn-sm"
                                   onclick="return confirm('Yakin ingin menghapus buku ini? Riwayat perawatannya juga akan terhapus (CASCADE).');">
                                    Hapus
                                </a>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>

</body>
</html>
```

> [!NOTE]
> **Catatan Alur PHP PDO pada `index.php`:**
> * **`BOOLEAN` Asli PostgreSQL:** Driver `pdo_pgsql` otomatis mengonversi tipe `BOOLEAN` menjadi `bool` asli (`true`/`false`) di PHP sehingga `if ($buku['status_tersedia'])` langsung valid tanpa pembandingan string `'t'`/`'f'`.
> * **Kompatibilitas Placeholder dengan `ATTR_EMULATE_PREPARES => false`:** Penggunaan `CONCAT_WS(' ', b.judul_buku, b.kode_isbn, b.penulis) ILIKE :keyword` membuat parameter `:keyword` muncul tepat satu kali, menghindari error `SQLSTATE[HY093]` pada *native prepared statement*.

---

## 4. Catatan Pengecekan Asisten (*Common Pitfalls*)

| No | Kesalahan Umum Mahasiswa | Gejala / Dampak Teknis | Cara Verifikasi & Koreksi Asisten |
| --- | --- | --- | --- |
| 1 | **Lupa memberi alias tabel pada kolom bersama (`id_kategori`)** | PostgreSQL menolak kueri `JOIN` dengan error: `ERROR: column reference "id_kategori" is ambiguous`. | Pastikan setiap kolom di `SELECT`, `ON`, `WHERE`, dan `GROUP BY` diawali alias tabel (`b.id_kategori`, `k.id_kategori`). |
| 2 | **Kolom non-agregasi tidak masuk `GROUP BY`** | Error khas ANSI SQL PostgreSQL: `ERROR: column "k.nama_kategori" must appear in the GROUP BY clause or be used in an aggregate function`. | Arahkan mahasiswa mendaftarkan seluruh kolom non-agregasi pada `SELECT` (`k.id_kategori, k.kode_kategori, k.nama_kategori, k.lokasi_rak`) ke klausa `GROUP BY`. |
| 3 | **Memakai `COUNT(*)` pada `LEFT JOIN`** | Kategori kosong (`SI-05`) tampil memiliki **`1` judul buku** padahal tidak ada buku sama sekali, karena `COUNT(*)` menghitung baris `NULL` hasil `LEFT JOIN`. | Wajib gunakan `COUNT(b.id_buku)` dan bungkus `SUM`/`AVG` dengan `COALESCE(..., 0)` agar kategori kosong tampil bersih `0` dan `0.00`. |
| 4 | **Menulis *wildcard* `ILIKE '%:keyword%'` di dalam string SQL** | Pencarian di `index.php` selalu menghasilkan 0 baris karena PDO memperlakukan `'%:keyword%'` sebagai teks literal, bukan *placeholder*. | Pastikan SQL hanya menulis `ILIKE :keyword`, sedangkan tanda `%` digabungkan di array PHP: `$params[':keyword'] = '%' . $keyword . '%';`. |
| 5 | **Lupa `PDO::ATTR_EMULATE_PREPARES => false` atau mengulang `:keyword`** | Tanpa `false`, PDO hanya mengemulasi *prepared statement* di sisi PHP. Jika `false` aktif tetapi `:keyword` dipakai berulang dengan 1 elemen `$params`, beberapa versi PDO melempar `SQLSTATE[HY093]`. | Cek array `$options` di `koneksi.php` agar 3 atribut wajib lengkap, lalu gunakan `CONCAT_WS(...) ILIKE :keyword` atau pisahkan nama placeholder (`:kw_judul`, `:kw_isbn`, `:kw_penulis`). |
| 6 | **Lupa `htmlspecialchars()` atau meneruskan `null` langsung di PHP 8.1+** | Mencetak `$buku['judul_buku']` langsung membuka celah XSS; meneruskan `$buku['email_donatur']` yang bernilai `null` ke `htmlspecialchars()` memicu *Deprecated warning*. | Pastikan seluruh variabel teks dibungkus `htmlspecialchars()` dan kolom *nullable* (`email_donatur`) dicek dengan `!== null` sebelum dicetak. |
| 7 | **Menjalankan `BEGIN;` tanpa menutup dengan `ROLLBACK;` / `COMMIT;`** | Perubahan pada Skenario B tidak muncul saat halaman `index.php` di-refresh di browser karena transaksi masih menggantung (*uncommitted*) di sesi pgAdmin 4. | Ingatkan mahasiswa mengecek panel *Messages* di pgAdmin 4 hingga muncul output `COMMIT` sebelum me-refresh browser. |
| 8 | **Memakai `INNER JOIN` untuk Tabel 1 (Statistik Kategori)** | Kategori kosong `SI-05` (*Sistem Cerdas & Robotika*) hilang dari Tabel 1 di `index.php`. | Cek halaman `index.php` di browser: Tabel 1 wajib menampilkan 4 baris kategori termasuk `SI-05` dengan `0 Judul` dan `0 Eks`. |
