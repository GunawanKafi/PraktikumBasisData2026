# Kunci Jawaban Tugas Praktik Modul 6: Integrasi Lanjutan PostgreSQL & Aplikasi CRUD PHP Utuh (`Create`, `Update`, `Delete`)

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Modern-336791?style=flat&logo=postgresql&logoColor=white)
![PHP](https://img.shields.io/badge/PHP-8.x%20PDO-777BB4?style=flat&logo=php&logoColor=white)
![Modul](https://img.shields.io/badge/Modul-6%20(CRUD%20Utuh)-2563eb?style=flat)
![Edisi](https://img.shields.io/badge/Edisi-Asisten%20Praktikum-16a34a?style=flat)

**Studi Kasus Berkesinambungan:** Sistem Informasi Inventaris & Perpustakaan Kampus  
**Nama Basis Data:** `db_perpustakaan_kampus`  
**Direktori Proyek Web:** `C:\laragon\www\si_perpustakaan\`  
**Prasyarat:** Melanjutkan `koneksi.php` dan `index.php` dari Modul 5  
**Standar Penulisan:** PostgreSQL Modern & PHP 8.x PDO (`snake_case`, *Prepared Statements* tanpa *string concatenation*, `bindValue()` eksplisit untuk `BOOLEAN` & `NULL`, klausa `RETURNING`, penanganan `SQLSTATE`, pola **Post/Redirect/Get (PRG)**, serta `htmlspecialchars()` untuk pencegahan XSS).

---

## Daftar Isi

1. [Kode Sumber `tambah.php` (Fitur Create)](#1-kode-sumber-tambahphp-fitur-create)
2. [Kode Sumber `edit.php` (Fitur Update Dua Fase)](#2-kode-sumber-editphp-fitur-update-dua-fase)
3. [Kode Sumber `hapus.php` (Fitur Delete & Uji `RESTRICT` vs `CASCADE`)](#3-kode-sumber-hapusphp-fitur-delete--uji-restrict-vs-cascade)
4. [Pembaruan `index.php` (Notifikasi PRG & Tombol Aksi CRUD)](#4-pembaruan-indexphp-notifikasi-prg--tombol-aksi-crud)
5. [Checklist Verifikasi Browser & Catatan Pengecekan Asisten (*Common Pitfalls*)](#5-checklist-verifikasi-browser--catatan-pengecekan-asisten-common-pitfalls)

---

## 1. Kode Sumber `tambah.php` (Fitur Create)

Simpan skrip berikut pada **`C:\laragon\www\si_perpustakaan\tambah.php`**. Skrip ini menerapkan pengikatan parameter eksplisit (`PDO::PARAM_BOOL` dan `PDO::PARAM_NULL`), klausa `RETURNING`, pola **Post/Redirect/Get (PRG)**, penanganan kode standar **`SQLSTATE`** (`23505`, `23503`, `23514`), serta *sticky form*.

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\tambah.php
 * DESKRIPSI : Fitur CREATE Data Buku Baru dengan PDO Prepared Statement,
 *             Parameter Binding Eksplisit, RETURNING, PRG, dan SQLSTATE
 * ============================================================================
 */

require_once 'koneksi.php';

// 1. Mengambil daftar kategori dari Tabel Induk untuk dropdown <select> dinamis
$sql_kategori = "
    SELECT id_kategori, kode_kategori, nama_kategori, lokasi_rak
    FROM kategori_buku
    ORDER BY nama_kategori ASC
";
$daftar_kategori = $pdo->query($sql_kategori)->fetchAll();

// 2. Inisialisasi variabel galat dan nilai awal form (untuk mekanisme Sticky Form)
$pesan_error = '';
$input = [
    'id_kategori'      => '',
    'kode_isbn'        => '',
    'judul_buku'       => '',
    'penulis'          => '',
    'tahun_terbit'     => (int) date('Y'),
    'jumlah_eksemplar' => 1,
    'harga_satuan'     => '0.00',
    'status_tersedia'  => true,
    'email_donatur'    => '',
    'sinopsis'         => '',
];

// 3. Memproses pengiriman form metode POST
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $input['id_kategori']      = isset($_POST['id_kategori']) ? (int) $_POST['id_kategori'] : 0;
    $input['kode_isbn']        = trim($_POST['kode_isbn'] ?? '');
    $input['judul_buku']       = trim($_POST['judul_buku'] ?? '');
    $input['penulis']          = trim($_POST['penulis'] ?? '');
    $input['tahun_terbit']     = isset($_POST['tahun_terbit']) ? (int) $_POST['tahun_terbit'] : 0;
    $input['jumlah_eksemplar'] = isset($_POST['jumlah_eksemplar']) ? (int) $_POST['jumlah_eksemplar'] : 0;
    $input['harga_satuan']     = trim($_POST['harga_satuan'] ?? '');
    $input['status_tersedia']  = isset($_POST['status_tersedia']) ? true : false;
    $input['email_donatur']    = trim($_POST['email_donatur'] ?? '');
    $input['sinopsis']         = trim($_POST['sinopsis'] ?? '');

    // Konversi input kosong ("") menjadi NULL murni untuk kolom opsional/UNIQUE
    $email_db    = ($input['email_donatur'] !== '') ? $input['email_donatur'] : null;
    $sinopsis_db = ($input['sinopsis'] !== '') ? $input['sinopsis'] : null;

    // Validasi dasar isian wajib sebelum eksekusi ke PostgreSQL
    if (
        $input['id_kategori'] <= 0 ||
        $input['kode_isbn'] === '' ||
        $input['judul_buku'] === '' ||
        $input['penulis'] === '' ||
        $input['harga_satuan'] === '' ||
        !is_numeric($input['harga_satuan'])
    ) {
        $pesan_error = 'Kategori, Kode ISBN, Judul Buku, Penulis, dan Harga Satuan (numerik) wajib diisi dengan benar!';
    } else {
        try {
            $sql_insert = "
                INSERT INTO buku (
                    id_kategori, kode_isbn, judul_buku, penulis,
                    tahun_terbit, jumlah_eksemplar, harga_satuan,
                    status_tersedia, email_donatur, sinopsis
                )
                VALUES (
                    :id_kategori, :kode_isbn, :judul_buku, :penulis,
                    :tahun_terbit, :jumlah_eksemplar, :harga_satuan,
                    :status_tersedia, :email_donatur, :sinopsis
                )
                RETURNING id_buku, kode_isbn, judul_buku
            ";

            $stmt = $pdo->prepare($sql_insert);
            $stmt->bindValue(':id_kategori', $input['id_kategori'], PDO::PARAM_INT);
            $stmt->bindValue(':kode_isbn', $input['kode_isbn'], PDO::PARAM_STR);
            $stmt->bindValue(':judul_buku', $input['judul_buku'], PDO::PARAM_STR);
            $stmt->bindValue(':penulis', $input['penulis'], PDO::PARAM_STR);
            $stmt->bindValue(':tahun_terbit', $input['tahun_terbit'], PDO::PARAM_INT);
            $stmt->bindValue(':jumlah_eksemplar', $input['jumlah_eksemplar'], PDO::PARAM_INT);
            $stmt->bindValue(':harga_satuan', $input['harga_satuan'], PDO::PARAM_STR);
            $stmt->bindValue(':status_tersedia', $input['status_tersedia'], PDO::PARAM_BOOL);
            $stmt->bindValue(
                ':email_donatur',
                $email_db,
                $email_db === null ? PDO::PARAM_NULL : PDO::PARAM_STR
            );
            $stmt->bindValue(
                ':sinopsis',
                $sinopsis_db,
                $sinopsis_db === null ? PDO::PARAM_NULL : PDO::PARAM_STR
            );

            $stmt->execute();
            $buku_baru = $stmt->fetch();

            // Pola PRG (Post/Redirect/Get) untuk mencegah double submit saat Refresh (F5)
            $pesan = "Buku \"{$buku_baru['judul_buku']}\" (ISBN: {$buku_baru['kode_isbn']}) berhasil ditambahkan dengan ID #{$buku_baru['id_buku']}.";
            header("Location: index.php?pesan=" . urlencode($pesan));
            exit;

        } catch (PDOException $e) {
            $sqlstate = $e->getCode();

            if ($sqlstate === '23505') {
                $pesan_error = 'Gagal Menyimpan (SQLSTATE 23505): Kode ISBN atau Email Donatur sudah terdaftar pada buku lain (UNIQUE Violation).';
            } elseif ($sqlstate === '23503') {
                $pesan_error = 'Gagal Menyimpan (SQLSTATE 23503): Kategori buku yang dipilih tidak valid di basis data (FOREIGN KEY Violation).';
            } elseif ($sqlstate === '23514') {
                $pesan_error = 'Gagal Menyimpan (SQLSTATE 23514): Tahun terbit (1900–2100), jumlah eksemplar (>= 0), atau harga satuan (>= 0) melanggar aturan CHECK Constraint.';
            } else {
                $pesan_error = 'Kesalahan basis data: ' . $e->getMessage();
            }
        }
    }
}
?>
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Tambah Buku Baru - SI Perpustakaan Kampus</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f1f5f9; color: #1e293b; margin: 0; padding: 24px; }
        .card { max-width: 720px; margin: 0 auto; background: #ffffff; padding: 24px 30px; border-radius: 8px; box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08); }
        h2 { margin-top: 0; color: #0f172a; border-bottom: 2px solid #e2e8f0; padding-bottom: 10px; }
        .form-group { margin-bottom: 14px; }
        label { display: block; font-weight: 600; margin-bottom: 6px; font-size: 14px; }
        input[type="text"], input[type="email"], input[type="number"], select, textarea {
            width: 100%; padding: 9px 12px; border: 1px solid #cbd5e1; border-radius: 4px; font-size: 14px; box-sizing: border-box;
        }
        textarea { resize: vertical; min-height: 75px; }
        .row-2col { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; }
        .row-3col { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 14px; }
        .alert-error { background-color: #fef2f2; border: 1px solid #f87171; color: #991b1b; padding: 12px 14px; border-radius: 6px; margin-bottom: 16px; font-size: 14px; }
        .btn { padding: 10px 18px; border: none; border-radius: 4px; cursor: pointer; font-size: 14px; font-weight: 600; text-decoration: none; display: inline-block; }
        .btn-success { background-color: #16a34a; color: #ffffff; }
        .btn-secondary { background-color: #64748b; color: #ffffff; margin-left: 8px; }
    </style>
</head>
<body>

<div class="card">
    <h2>Tambah Koleksi Buku Baru</h2>

    <?php if ($pesan_error !== ''): ?>
        <div class="alert-error">
            <strong>Peringatan:</strong> <?= htmlspecialchars($pesan_error, ENT_QUOTES, 'UTF-8') ?>
        </div>
    <?php endif; ?>

    <form method="POST" action="tambah.php">
        <div class="form-group">
            <label for="id_kategori">Kategori Buku &amp; Lokasi Rak *</label>
            <select id="id_kategori" name="id_kategori" required>
                <option value="">-- Pilih Kategori Buku --</option>
                <?php foreach ($daftar_kategori as $kat): ?>
                    <option value="<?= (int) $kat['id_kategori'] ?>"
                        <?= ((int) $input['id_kategori'] === (int) $kat['id_kategori']) ? 'selected' : '' ?>>
                        <?= htmlspecialchars($kat['kode_kategori'] . ' - ' . $kat['nama_kategori'] . ' (' . $kat['lokasi_rak'] . ')', ENT_QUOTES, 'UTF-8') ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>

        <div class="row-2col">
            <div class="form-group">
                <label for="kode_isbn">Kode ISBN (Unik) *</label>
                <input type="text" id="kode_isbn" name="kode_isbn" maxlength="20" required
                       value="<?= htmlspecialchars($input['kode_isbn'], ENT_QUOTES, 'UTF-8') ?>"
                       placeholder="Contoh: 978-602-401-01">
            </div>
            <div class="form-group">
                <label for="penulis">Nama Penulis *</label>
                <input type="text" id="penulis" name="penulis" maxlength="100" required
                       value="<?= htmlspecialchars($input['penulis'], ENT_QUOTES, 'UTF-8') ?>"
                       placeholder="Nama lengkap penulis">
            </div>
        </div>

        <div class="form-group">
            <label for="judul_buku">Judul Buku *</label>
            <input type="text" id="judul_buku" name="judul_buku" maxlength="150" required
                   value="<?= htmlspecialchars($input['judul_buku'], ENT_QUOTES, 'UTF-8') ?>"
                   placeholder="Masukkan judul lengkap buku">
        </div>

        <div class="row-3col">
            <div class="form-group">
                <label for="tahun_terbit">Tahun Terbit (1900–2100) *</label>
                <input type="number" id="tahun_terbit" name="tahun_terbit" min="1900" max="2100" required
                       value="<?= (int) $input['tahun_terbit'] ?>">
            </div>
            <div class="form-group">
                <label for="jumlah_eksemplar">Jumlah Eksemplar *</label>
                <input type="number" id="jumlah_eksemplar" name="jumlah_eksemplar" min="0" required
                       value="<?= (int) $input['jumlah_eksemplar'] ?>">
            </div>
            <div class="form-group">
                <label for="harga_satuan">Harga Satuan (Rp) *</label>
                <input type="number" id="harga_satuan" name="harga_satuan" step="0.01" min="0" required
                       value="<?= htmlspecialchars((string) $input['harga_satuan'], ENT_QUOTES, 'UTF-8') ?>">
            </div>
        </div>

        <div class="form-group">
            <label for="email_donatur">Email Donatur (Opsional &amp; Unik)</label>
            <input type="email" id="email_donatur" name="email_donatur" maxlength="120"
                   value="<?= htmlspecialchars($input['email_donatur'], ENT_QUOTES, 'UTF-8') ?>"
                   placeholder="Kosongkan jika bukan buku donasi">
        </div>

        <div class="form-group">
            <label for="sinopsis">Sinopsis Buku (Opsional)</label>
            <textarea id="sinopsis" name="sinopsis" placeholder="Ringkasan singkat isi buku..."><?= htmlspecialchars($input['sinopsis'], ENT_QUOTES, 'UTF-8') ?></textarea>
        </div>

        <div class="form-group">
            <label style="font-weight: normal; cursor: pointer;">
                <input type="checkbox" name="status_tersedia" value="1" <?= $input['status_tersedia'] ? 'checked' : '' ?>>
                <strong>Status Buku Tersedia untuk Dipinjam</strong> (<code>BOOLEAN TRUE</code>)
            </label>
        </div>

        <div style="margin-top: 20px;">
            <button type="submit" class="btn btn-success">Simpan Buku</button>
            <a href="index.php" class="btn btn-secondary">Batal &amp; Kembali</a>
        </div>
    </form>
</div>

</body>
</html>
```

---

## 2. Kode Sumber `edit.php` (Fitur Update Dua Fase)

Simpan skrip berikut pada **`C:\laragon\www\si_perpustakaan\edit.php`**. Fase 1 (`GET`) memvalidasi `id_buku` dan menarik data lama dari PostgreSQL; Fase 2 (`POST`) menyimpan pembaruan secara presisi pada `WHERE id_buku = :id_buku` dengan `RETURNING`, `SQLSTATE`, dan penanganan nilai `null` berbasis `?? ''` agar bebas *Deprecated Warning* di PHP 8.1+.

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\edit.php
 * DESKRIPSI : Fitur UPDATE Dua Fase (GET -> Form Terisi -> POST -> PRG)
 *             Berdasarkan Primary Key (id_buku)
 * ============================================================================
 */

require_once 'koneksi.php';

// ----------------------------------------------------------------------------
// FASE 1 (GET / Validasi ID): Mengambil ID Buku dari URL atau Hidden Input POST
// ----------------------------------------------------------------------------
$id_buku = isset($_GET['id'])
    ? (int) $_GET['id']
    : (isset($_POST['id_buku']) ? (int) $_POST['id_buku'] : 0);

if ($id_buku <= 0) {
    header("Location: index.php?error=" . urlencode("Parameter ID buku tidak valid!"));
    exit;
}

// Mengambil daftar kategori untuk dropdown <select>
$sql_kategori = "
    SELECT id_kategori, kode_kategori, nama_kategori, lokasi_rak
    FROM kategori_buku
    ORDER BY nama_kategori ASC
";
$daftar_kategori = $pdo->query($sql_kategori)->fetchAll();

// Mengambil data buku lama menggunakan Prepared Statement
$stmt_lama = $pdo->prepare("SELECT * FROM buku WHERE id_buku = :id");
$stmt_lama->bindValue(':id', $id_buku, PDO::PARAM_INT);
$stmt_lama->execute();
$data_buku = $stmt_lama->fetch();

// Jika ID tidak ditemukan di basis data, kembalikan ke halaman utama
if (!$data_buku) {
    header("Location: index.php?error=" . urlencode("Data buku dengan ID #{$id_buku} tidak ditemukan!"));
    exit;
}

$pesan_error = '';

// ----------------------------------------------------------------------------
// FASE 2 (POST): Memproses Pembaruan Data Buku & Sticky Form Saat Galat
// ----------------------------------------------------------------------------
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $data_buku['id_kategori']      = isset($_POST['id_kategori']) ? (int) $_POST['id_kategori'] : 0;
    $data_buku['kode_isbn']        = trim($_POST['kode_isbn'] ?? '');
    $data_buku['judul_buku']       = trim($_POST['judul_buku'] ?? '');
    $data_buku['penulis']          = trim($_POST['penulis'] ?? '');
    $data_buku['tahun_terbit']     = isset($_POST['tahun_terbit']) ? (int) $_POST['tahun_terbit'] : 0;
    $data_buku['jumlah_eksemplar'] = isset($_POST['jumlah_eksemplar']) ? (int) $_POST['jumlah_eksemplar'] : 0;
    $data_buku['harga_satuan']     = trim($_POST['harga_satuan'] ?? '');
    $data_buku['status_tersedia']  = isset($_POST['status_tersedia']) ? true : false;
    $data_buku['email_donatur']    = trim($_POST['email_donatur'] ?? '');
    $data_buku['sinopsis']         = trim($_POST['sinopsis'] ?? '');

    // Konversi input kosong ("") menjadi NULL murni
    $email_db    = ($data_buku['email_donatur'] !== '') ? $data_buku['email_donatur'] : null;
    $sinopsis_db = ($data_buku['sinopsis'] !== '') ? $data_buku['sinopsis'] : null;

    if (
        $data_buku['id_kategori'] <= 0 ||
        $data_buku['kode_isbn'] === '' ||
        $data_buku['judul_buku'] === '' ||
        $data_buku['penulis'] === '' ||
        $data_buku['harga_satuan'] === '' ||
        !is_numeric($data_buku['harga_satuan'])
    ) {
        $pesan_error = 'Kategori, Kode ISBN, Judul Buku, Penulis, dan Harga Satuan wajib diisi dengan benar!';
    } else {
        try {
            $sql_update = "
                UPDATE buku
                SET
                    id_kategori      = :id_kategori,
                    kode_isbn        = :kode_isbn,
                    judul_buku       = :judul_buku,
                    penulis          = :penulis,
                    tahun_terbit     = :tahun_terbit,
                    jumlah_eksemplar = :jumlah_eksemplar,
                    harga_satuan     = :harga_satuan,
                    status_tersedia  = :status_tersedia,
                    email_donatur    = :email_donatur,
                    sinopsis         = :sinopsis
                WHERE id_buku = :id_buku
                RETURNING id_buku, kode_isbn, judul_buku
            ";

            $stmt_up = $pdo->prepare($sql_update);
            $stmt_up->bindValue(':id_kategori', $data_buku['id_kategori'], PDO::PARAM_INT);
            $stmt_up->bindValue(':kode_isbn', $data_buku['kode_isbn'], PDO::PARAM_STR);
            $stmt_up->bindValue(':judul_buku', $data_buku['judul_buku'], PDO::PARAM_STR);
            $stmt_up->bindValue(':penulis', $data_buku['penulis'], PDO::PARAM_STR);
            $stmt_up->bindValue(':tahun_terbit', $data_buku['tahun_terbit'], PDO::PARAM_INT);
            $stmt_up->bindValue(':jumlah_eksemplar', $data_buku['jumlah_eksemplar'], PDO::PARAM_INT);
            $stmt_up->bindValue(':harga_satuan', $data_buku['harga_satuan'], PDO::PARAM_STR);
            $stmt_up->bindValue(':status_tersedia', $data_buku['status_tersedia'], PDO::PARAM_BOOL);
            $stmt_up->bindValue(
                ':email_donatur',
                $email_db,
                $email_db === null ? PDO::PARAM_NULL : PDO::PARAM_STR
            );
            $stmt_up->bindValue(
                ':sinopsis',
                $sinopsis_db,
                $sinopsis_db === null ? PDO::PARAM_NULL : PDO::PARAM_STR
            );
            $stmt_up->bindValue(':id_buku', $id_buku, PDO::PARAM_INT);

            $stmt_up->execute();
            $hasil = $stmt_up->fetch();

            $pesan = "Data buku \"{$hasil['judul_buku']}\" (ISBN: {$hasil['kode_isbn']}, ID #{$hasil['id_buku']}) berhasil diperbarui.";
            header("Location: index.php?pesan=" . urlencode($pesan));
            exit;

        } catch (PDOException $e) {
            $sqlstate = $e->getCode();

            if ($sqlstate === '23505') {
                $pesan_error = 'Gagal Memperbarui (SQLSTATE 23505): Kode ISBN atau Email Donatur sudah digunakan oleh buku lain (UNIQUE Violation).';
            } elseif ($sqlstate === '23503') {
                $pesan_error = 'Gagal Memperbarui (SQLSTATE 23503): Kategori buku yang dipilih tidak valid di basis data (FOREIGN KEY Violation).';
            } elseif ($sqlstate === '23514') {
                $pesan_error = 'Gagal Memperbarui (SQLSTATE 23514): Tahun terbit, jumlah eksemplar, atau harga satuan melanggar aturan CHECK Constraint.';
            } else {
                $pesan_error = 'Kesalahan basis data: ' . $e->getMessage();
            }
        }
    }
}
?>
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Edit Data Buku - SI Perpustakaan Kampus</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f1f5f9; color: #1e293b; margin: 0; padding: 24px; }
        .card { max-width: 720px; margin: 0 auto; background: #ffffff; padding: 24px 30px; border-radius: 8px; box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08); }
        h2 { margin-top: 0; color: #0f172a; border-bottom: 2px solid #e2e8f0; padding-bottom: 10px; }
        .form-group { margin-bottom: 14px; }
        label { display: block; font-weight: 600; margin-bottom: 6px; font-size: 14px; }
        input[type="text"], input[type="email"], input[type="number"], select, textarea {
            width: 100%; padding: 9px 12px; border: 1px solid #cbd5e1; border-radius: 4px; font-size: 14px; box-sizing: border-box;
        }
        textarea { resize: vertical; min-height: 75px; }
        .row-2col { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; }
        .row-3col { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 14px; }
        .alert-error { background-color: #fef2f2; border: 1px solid #f87171; color: #991b1b; padding: 12px 14px; border-radius: 6px; margin-bottom: 16px; font-size: 14px; }
        .btn { padding: 10px 18px; border: none; border-radius: 4px; cursor: pointer; font-size: 14px; font-weight: 600; text-decoration: none; display: inline-block; }
        .btn-primary { background-color: #2563eb; color: #ffffff; }
        .btn-secondary { background-color: #64748b; color: #ffffff; margin-left: 8px; }
    </style>
</head>
<body>

<div class="card">
    <h2>Edit Data Buku (ID #<?= (int) $id_buku ?>)</h2>

    <?php if ($pesan_error !== ''): ?>
        <div class="alert-error">
            <strong>Peringatan:</strong> <?= htmlspecialchars($pesan_error, ENT_QUOTES, 'UTF-8') ?>
        </div>
    <?php endif; ?>

    <form method="POST" action="edit.php?id=<?= (int) $id_buku ?>">
        <!-- Hidden Input Primary Key id_buku -->
        <input type="hidden" name="id_buku" value="<?= (int) $id_buku ?>">

        <div class="form-group">
            <label for="id_kategori">Kategori Buku &amp; Lokasi Rak *</label>
            <select id="id_kategori" name="id_kategori" required>
                <?php foreach ($daftar_kategori as $kat): ?>
                    <option value="<?= (int) $kat['id_kategori'] ?>"
                        <?= ((int) $data_buku['id_kategori'] === (int) $kat['id_kategori']) ? 'selected' : '' ?>>
                        <?= htmlspecialchars($kat['kode_kategori'] . ' - ' . $kat['nama_kategori'] . ' (' . $kat['lokasi_rak'] . ')', ENT_QUOTES, 'UTF-8') ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>

        <div class="row-2col">
            <div class="form-group">
                <label for="kode_isbn">Kode ISBN (Unik) *</label>
                <input type="text" id="kode_isbn" name="kode_isbn" maxlength="20" required
                       value="<?= htmlspecialchars($data_buku['kode_isbn'], ENT_QUOTES, 'UTF-8') ?>">
            </div>
            <div class="form-group">
                <label for="penulis">Nama Penulis *</label>
                <input type="text" id="penulis" name="penulis" maxlength="100" required
                       value="<?= htmlspecialchars($data_buku['penulis'], ENT_QUOTES, 'UTF-8') ?>">
            </div>
        </div>

        <div class="form-group">
            <label for="judul_buku">Judul Buku *</label>
            <input type="text" id="judul_buku" name="judul_buku" maxlength="150" required
                   value="<?= htmlspecialchars($data_buku['judul_buku'], ENT_QUOTES, 'UTF-8') ?>">
        </div>

        <div class="row-3col">
            <div class="form-group">
                <label for="tahun_terbit">Tahun Terbit (1900–2100) *</label>
                <input type="number" id="tahun_terbit" name="tahun_terbit" min="1900" max="2100" required
                       value="<?= (int) $data_buku['tahun_terbit'] ?>">
            </div>
            <div class="form-group">
                <label for="jumlah_eksemplar">Jumlah Eksemplar *</label>
                <input type="number" id="jumlah_eksemplar" name="jumlah_eksemplar" min="0" required
                       value="<?= (int) $data_buku['jumlah_eksemplar'] ?>">
            </div>
            <div class="form-group">
                <label for="harga_satuan">Harga Satuan (Rp) *</label>
                <input type="number" id="harga_satuan" name="harga_satuan" step="0.01" min="0" required
                       value="<?= htmlspecialchars((string) $data_buku['harga_satuan'], ENT_QUOTES, 'UTF-8') ?>">
            </div>
        </div>

        <div class="form-group">
            <label for="email_donatur">Email Donatur (Opsional &amp; Unik)</label>
            <input type="email" id="email_donatur" name="email_donatur" maxlength="120"
                   value="<?= htmlspecialchars($data_buku['email_donatur'] ?? '', ENT_QUOTES, 'UTF-8') ?>"
                   placeholder="Kosongkan jika bukan buku donasi">
        </div>

        <div class="form-group">
            <label for="sinopsis">Sinopsis Buku (Opsional)</label>
            <textarea id="sinopsis" name="sinopsis"><?= htmlspecialchars($data_buku['sinopsis'] ?? '', ENT_QUOTES, 'UTF-8') ?></textarea>
        </div>

        <div class="form-group">
            <label style="font-weight: normal; cursor: pointer;">
                <input type="checkbox" name="status_tersedia" value="1" <?= $data_buku['status_tersedia'] ? 'checked' : '' ?>>
                <strong>Status Buku Tersedia untuk Dipinjam</strong> (<code>BOOLEAN TRUE</code>)
            </label>
        </div>

        <div style="margin-top: 20px;">
            <button type="submit" class="btn btn-primary">Simpan Perubahan</button>
            <a href="index.php" class="btn btn-secondary">Batal</a>
        </div>
    </form>
</div>

</body>
</html>
```

---

## 3. Kode Sumber `hapus.php` (Fitur Delete & Uji `RESTRICT` vs `CASCADE`)

Simpan skrip berikut pada **`C:\laragon\www\si_perpustakaan\hapus.php`**. Skrip ini menangani penghapusan data anak (`buku` dengan `ON DELETE CASCADE` ke `riwayat_perawatan_buku`) sekaligus pengujian penghapusan data induk (`kategori_buku` dengan proteksi `ON DELETE RESTRICT` yang memicu **`SQLSTATE 23503`**).

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\hapus.php
 * DESKRIPSI : Fitur DELETE Aman untuk Buku (CASCADE) & Kategori (RESTRICT)
 *             dengan Penanganan Eksepsi Foreign Key (SQLSTATE 23503)
 * ============================================================================
 */

require_once 'koneksi.php';

// Menangkap tipe entitas ('buku' sebagai default, atau 'kategori') dan ID target
$tipe = trim($_GET['tipe'] ?? 'buku');
$id   = isset($_GET['id']) ? (int) $_GET['id'] : 0;

if ($id <= 0) {
    header("Location: index.php?error=" . urlencode("Parameter ID penghapusan tidak valid!"));
    exit;
}

try {
    if ($tipe === 'kategori') {
        // --------------------------------------------------------------------
        // SKENARIO B: Hapus Kategori Buku (Tabel Induk -> ON DELETE RESTRICT)
        // --------------------------------------------------------------------
        $sql = "
            DELETE FROM kategori_buku
            WHERE id_kategori = :id
            RETURNING kode_kategori, nama_kategori
        ";
        $stmt = $pdo->prepare($sql);
        $stmt->bindValue(':id', $id, PDO::PARAM_INT);
        $stmt->execute();

        $terhapus = $stmt->fetch();
        if ($terhapus) {
            $pesan = "Kategori \"{$terhapus['nama_kategori']}\" ({$terhapus['kode_kategori']}) berhasil dihapus dari basis data.";
            header("Location: index.php?pesan=" . urlencode($pesan));
        } else {
            header("Location: index.php?error=" . urlencode("Data kategori dengan ID #{$id} tidak ditemukan."));
        }
        exit;

    } else {
        // --------------------------------------------------------------------
        // SKENARIO A (Default / tipe=buku): Hapus Buku (ON DELETE CASCADE)
        // Riwayat pada tabel riwayat_perawatan_buku otomatis ikut dibersihkan
        // --------------------------------------------------------------------
        $sql = "
            DELETE FROM buku
            WHERE id_buku = :id
            RETURNING kode_isbn, judul_buku
        ";
        $stmt = $pdo->prepare($sql);
        $stmt->bindValue(':id', $id, PDO::PARAM_INT);
        $stmt->execute();

        $terhapus = $stmt->fetch();
        if ($terhapus) {
            $pesan = "Buku \"{$terhapus['judul_buku']}\" (ISBN: {$terhapus['kode_isbn']}) beserta seluruh riwayat perawatannya berhasil dihapus.";
            header("Location: index.php?pesan=" . urlencode($pesan));
        } else {
            header("Location: index.php?error=" . urlencode("Data buku dengan ID #{$id} tidak ditemukan."));
        }
        exit;
    }

} catch (PDOException $e) {
    // Menangkap pelanggaran FOREIGN KEY CONSTRAINT (ON DELETE RESTRICT -> SQLSTATE 23503)
    if ($e->getCode() === '23503') {
        $peringatan = "Penghapusan Ditolak oleh PostgreSQL (SQLSTATE 23503 - ON DELETE RESTRICT): Kategori ini tidak dapat dihapus karena masih memiliki koleksi buku yang terdaftar di dalamnya!";
        header("Location: index.php?error=" . urlencode($peringatan));
        exit;
    }

    // Penanganan galat basis data lainnya
    header("Location: index.php?error=" . urlencode("Gagal menghapus data: " . $e->getMessage()));
    exit;
}
```

---

## 4. Pembaruan `index.php` (Notifikasi PRG & Tombol Aksi CRUD)

Perbarui file **`C:\laragon\www\si_perpustakaan\index.php`** dari Modul 5 menjadi versi CRUD lengkap berikut agar menangkap notifikasi `$_GET['pesan']` (hijau) dan `$_GET['error']` (merah) serta mengaktifkan seluruh tombol aksi CRUD.

```php
<?php
/**
 * ============================================================================
 * FILE      : C:\laragon\www\si_perpustakaan\index.php
 * DESKRIPSI : Dashboard Utama CRUD Utuh (Read, Filter Aman, Notifikasi PRG,
 *             dan Tautan Create/Update/Delete) SI Perpustakaan Kampus
 * ============================================================================
 */

require_once 'koneksi.php';

// Menangkap notifikasi hasil PRG dari tambah.php, edit.php, dan hapus.php
$pesan_sukses = trim($_GET['pesan'] ?? '');
$pesan_error  = trim($_GET['error'] ?? '');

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

if ($keyword !== '') {
    $sql_buku .= " AND CONCAT_WS(' ', b.judul_buku, b.kode_isbn, b.penulis) ILIKE :keyword";
    $params[':keyword'] = '%' . $keyword . '%';
}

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
        .container { max-width: 1220px; margin: 0 auto; }
        .card { background: #ffffff; padding: 22px 26px; border-radius: 8px; box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06); margin-bottom: 24px; }
        h1 { margin: 0 0 6px 0; font-size: 24px; color: #0f172a; }
        h2 { margin: 0 0 14px 0; font-size: 18px; color: #0f172a; border-bottom: 2px solid #e2e8f0; padding-bottom: 8px; }
        .subtitle { margin: 0; color: #475569; font-size: 14px; }
        .alert { padding: 13px 16px; border-radius: 6px; margin-bottom: 20px; font-size: 14px; }
        .alert-success { background-color: #dcfce7; border: 1px solid #4ade80; color: #166534; }
        .alert-error   { background-color: #fef2f2; border: 1px solid #f87171; color: #991b1b; }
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
        <p class="subtitle">Aplikasi CRUD Utuh PostgreSQL &amp; PHP 8.x PDO (Create, Read, Update, Delete &amp; Integritas Referensial)</p>
    </div>

    <!-- PITA NOTIFIKASI PRG (XSS-Safe via htmlspecialchars) -->
    <?php if ($pesan_sukses !== ''): ?>
        <div class="alert alert-success">
            <strong>Berhasil:</strong> <?= htmlspecialchars($pesan_sukses, ENT_QUOTES, 'UTF-8') ?>
        </div>
    <?php endif; ?>

    <?php if ($pesan_error !== ''): ?>
        <div class="alert alert-error">
            <strong>Peringatan Sistem:</strong> <?= htmlspecialchars($pesan_error, ENT_QUOTES, 'UTF-8') ?>
        </div>
    <?php endif; ?>

    <!-- =================================================================== -->
    <!-- TABEL 1: Rekapitulasi Statistik per Kategori & Uji RESTRICT         -->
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
                    <th class="text-center" style="width: 135px;">Uji Hapus Induk</th>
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
                                   onclick="return confirm('Yakin ingin menghapus kategori ini? (Akan ditolak oleh ON DELETE RESTRICT jika masih memiliki buku)');">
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
    <!-- TABEL 2: Daftar Koleksi Buku & Operasi CRUD Penuh                   -->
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
                    <th class="text-center" style="width: 130px;">Aksi CRUD</th>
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
                                <a href="edit.php?id=<?= (int) $buku['id_buku'] ?>" class="btn btn-warning btn-sm">Edit</a>
                                <a href="hapus.php?id=<?= (int) $buku['id_buku'] ?>"
                                   class="btn btn-danger btn-sm"
                                   onclick="return confirm('Yakin ingin menghapus buku ini? Riwayat perawatannya juga akan terhapus otomatis (ON DELETE CASCADE).');">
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

---

## 5. Checklist Verifikasi Browser & Catatan Pengecekan Asisten (*Common Pitfalls*)

### A. Checklist Verifikasi Cepat (`http://localhost/si_perpustakaan/`)

- [ ] **Create & `RETURNING` (`tambah.php`):** Tambah buku baru dengan `email_donatur` kosong dan `status_tersedia` dicentang, lalu ulangi dengan `status_tersedia` **tidak dicentang** (`FALSE`) untuk membuktikan `PDO::PARAM_BOOL` dan `PDO::PARAM_NULL`.
- [ ] **Uji `SQLSTATE 23505` (UNIQUE):** Masukkan `kode_isbn` yang sudah ada (misal `978-602-101-01`) → kotak peringatan merah tampil dan isian form tetap terjaga (*sticky form*).
- [ ] **Uji `SQLSTATE 23514` (CHECK):** Kirim `jumlah_eksemplar = -5` atau `tahun_terbit = 1800` (ubah atribut HTML via DevTools) → error `23514` tertangkap rapi.
- [ ] **Update Dua Fase (`edit.php`):** Edit buku yang memiliki `email_donatur = NULL` → bebas *Deprecated Warning* PHP 8, dropdown kategori otomatis terpilih (`selected`), dan perubahan langsung memperbarui Tabel 1 & Tabel 2 setelah redirect PRG.
- [ ] **Uji `ON DELETE RESTRICT` (`23503`):** Klik **Hapus Kategori** pada kategori yang masih memiliki buku (`BD-01`) → wajib tampil pita merah `SQLSTATE 23503`.
- [ ] **Uji Hapus Kategori Kosong:** Klik **Hapus Kategori** pada kategori kosong (`SI-05`) → wajib berhasil dengan pita hijau.
- [ ] **Uji `ON DELETE CASCADE`:** Klik **Hapus** pada buku yang memiliki catatan di `riwayat_perawatan_buku` (`id_buku = 1` atau `5`) → pastikan catatan terkait di `riwayat_perawatan_buku` ikut terhapus otomatis di pgAdmin 4.

### B. Catatan Pengecekan Asisten (*Common Pitfalls*)

| No | Kesalahan Umum Mahasiswa | Gejala / Dampak Teknis | Cara Verifikasi & Koreksi Asisten |
| --- | --- | --- | --- |
| 1 | **Mengirim `false` PHP langsung di array `$stmt->execute([...])`** | Saat *checkbox* `status_tersedia` tidak dicentang, PHP mengonversi `false` menjadi `""`, sehingga PostgreSQL menolak kueri dengan error `SQLSTATE[22P02]: invalid input syntax for type boolean: ""`. | Wajib menggunakan `$stmt->bindValue(':status_tersedia', $status, PDO::PARAM_BOOL)` pada `tambah.php` dan `edit.php`. |
| 2 | **Lupa mengubah `""` menjadi `null` pada `email_donatur`** | Buku pertama tanpa email donatur menyimpan string kosong `''`; ketika buku kedua juga tanpa email donatur, PostgreSQL melempar `SQLSTATE 23505` (*duplicate key* `uq_buku_email_donatur`). | Pastikan konversi `$email_db = ($input['email_donatur'] !== '') ? $input['email_donatur'] : null;` diikuti `PDO::PARAM_NULL` saat nilainya `null`. |
| 3 | **Lupa menulis `exit;` setelah `header("Location: ...")`** | Skrip PHP terus mengeksekusi baris di bawahnya meskipun header redirect sudah dikirim (validasi ID tidak valid bisa tembus ke kueri SQL). | Periksa setiap baris `header("Location: ...")` pada `tambah.php`, `edit.php`, dan `hapus.php`; wajib diikuti `exit;` tepat di baris berikutnya. |
| 4 | **Salah membandingkan kode `SQLSTATE` (`=== 23503` tanpa kutip)** | `$e->getCode()` pada `PDOException` mengembalikan **string** `'23503'`, sehingga perbandingan ketat dengan integer selalu bernilai `false` dan peringatan ramah `RESTRICT` tidak muncul. | Pastikan perbandingan ketat memakai string 5 karakter: `'23503'`, `'23505'`, dan `'23514'`. |
| 5 | **Melewatkan nilai `null` langsung ke `htmlspecialchars()` di `edit.php`** | Pada PHP 8.1+, membuka halaman edit untuk buku dengan `email_donatur` atau `sinopsis` bernilai `NULL` memunculkan *Deprecated Warning*. | Wajib gunakan operator *null coalescing* `?? ''`: `htmlspecialchars($data_buku['email_donatur'] ?? '', ENT_QUOTES, 'UTF-8')`. |
| 6 | **Lupa `urlencode()` saat menyisipkan pesan ke URL redirect** | Pesan dari `RETURNING` yang mengandung karakter `#` (seperti `ID #7`) atau `&` terpotong di URL sehingga notifikasi di `index.php` hilang sebagian. | Selalu bungkus string pesan dengan `urlencode($pesan)` pada setiap redirect `?pesan=` dan `?error=`. |
| 7 | **Lupa *hidden input* `id_buku` atau salah nama kolom di `edit.php`** | Mengirim form edit gagal menemukan ID saat `POST` atau menyalin nama kolom `id_mahasiswa` dari modul contoh sehingga memicu *Undefined array key*. | Pastikan `<input type="hidden" name="id_buku" ...>` hadir dan seluruh nama kolom sesuai skema `db_perpustakaan_kampus`. |
| 8 | **Lupa `htmlspecialchars()` pada pita notifikasi `$_GET['pesan']` / `$_GET['error']`** | Membuka celah *Reflected XSS* melalui parameter URL `index.php?pesan=...`. | Periksa baris cetak notifikasi di `index.php`; wajib dibungkus `htmlspecialchars(..., ENT_QUOTES, 'UTF-8')`. |
