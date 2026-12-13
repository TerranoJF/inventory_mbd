# Inventory MBD API

REST API untuk mengelola persediaan barang. Aplikasi menggunakan Node.js, Express, MySQL, dan stored procedure. Perubahan stok dilakukan otomatis oleh trigger MySQL ketika transaksi barang masuk atau barang keluar dibuat, diubah, atau dinonaktifkan.

## Fitur

- Login dan autentikasi menggunakan JWT.
- Pengelolaan akun pengguna dengan role `ADMIN`, `PETUGAS`, dan `MANAGER`.
- CRUD barang, barang masuk, dan barang keluar.
- Laporan stok serta laporan transaksi berdasarkan rentang tanggal.
- Hak akses diperiksa di API dan stored procedure; akun koneksi database juga dibatasi dengan grant `EXECUTE`.

## Persyaratan

- Node.js 18 atau lebih baru dan npm.
- MySQL yang mendukung stored procedure, function, view, trigger, dan `SIGNAL SQLSTATE`.
- Akses administrator MySQL untuk membuat database dan akun aplikasi.

## Setup lokal

### 1. Pasang dependensi

Dari direktori project:

```powershell
npm install
```

### 2. Siapkan konfigurasi

Project menyediakan contoh konfigurasi bernama `.env example`. Jika file `.env` belum ada, salin contoh tersebut:

```powershell
Copy-Item ".env example" .env
```

Isi `.env` dengan konfigurasi lingkungan Anda:

| Variabel | Kegunaan |
| --- | --- |
| `PORT` | Port HTTP API (default aplikasi: `3000`) |
| `DB_HOST`, `DB_PORT` | Host dan port MySQL |
| `DB_USER`, `DB_PASSWORD` | Ada di file contoh, tetapi saat ini tidak digunakan oleh aplikasi; koneksi memakai akun per role di bawah |
| `DB_NAME` | Database aplikasi (default skema: `inventory_mbd`) |
| `JWT_SECRET` | Secret untuk menandatangani JWT; ganti dengan nilai acak yang kuat |
| `DB_LOGIN_USER`, `DB_LOGIN_PASSWORD` | Akun database untuk endpoint login |
| `DB_ADMIN_USER`, `DB_ADMIN_PASSWORD` | Akun database untuk role aplikasi `ADMIN` |
| `DB_PETUGAS_USER`, `DB_PETUGAS_PASSWORD` | Akun database untuk role aplikasi `PETUGAS` |
| `DB_MANAGER_USER`, `DB_MANAGER_PASSWORD` | Akun database untuk role aplikasi `MANAGER` |

`database/userPrevilage.sql` membuat akun MySQL dengan nama, password, dan host yang ditentukan di dalam skrip. Nilai akun tersebut harus cocok dengan variabel `DB_*_USER` dan `DB_*_PASSWORD` di `.env`. Jika mengubah kredensial atau host, ubah skrip SQL dan konfigurasi aplikasi secara bersamaan. Jangan gunakan kredensial contoh untuk deployment; jangan commit `.env`.

### 3. Buat database dan stored procedure

> **Peringatan:** `database/schema.sql` menjalankan `DROP DATABASE IF EXISTS inventory_mbd`. Menjalankan installer akan menghapus database `inventory_mbd` yang sudah ada beserta datanya. Backup terlebih dahulu dan jangan jalankan installer ini pada database produksi.

`install.sql` menggunakan perintah `SOURCE` dengan path relatif. Jalankan MySQL client dari folder `database`:

```cmd
cd /d C:\laragon\www\inventory_mbd\database
mysql -u root -p
```

Setelah masuk ke prompt MySQL:

```sql
SOURCE install.sql;
```

Jika MySQL client tidak dikenali, tambahkan folder `bin` instalasi MySQL/Laragon ke `PATH`, atau jalankan `mysql.exe` menggunakan path lengkap. Pastikan MySQL berjalan dan user administrator memiliki hak membuat database, function, procedure, trigger, view, serta akun dan grant.

Installer juga menjalankan `database/seeder.sql`. Data awal berisi akun contoh dan barang; ubah atau hapus kredensial awal sebelum penggunaan di luar lingkungan lokal. Password akun contoh disimpan sebagai hash di database, sedangkan akun MySQL untuk koneksi aplikasi didefinisikan terpisah di `database/userPrevilage.sql`.

### 4. Jalankan API

Mode pengembangan dengan restart otomatis:

```powershell
npm run dev
```

Mode biasa:

```powershell
npm start
```

Server berjalan di `http://localhost:3000` secara default. Port dapat diubah melalui `PORT`. Periksa status server:

```http
GET /
```

Respons:

```json
{
  "message": "API inventory_mbd MBD berjalan"
}
```

## Penggunaan API

Semua request yang mengirim body harus memakai `Content-Type: application/json`. Login tidak membutuhkan token. Endpoint lainnya memerlukan header:

```http
Authorization: Bearer <token>
```

### Login

```http
POST /api/auth/login
Content-Type: application/json
```

```json
{
  "username": "nama_pengguna",
  "password": "kata_sandi"
}
```

Respons sukses berisi `token` dan data pengguna. Sertakan token itu pada request berikutnya. Token berlaku selama 1000 jam menurut konfigurasi saat ini.

### Daftar endpoint

| Role | Method | Endpoint | Keterangan |
| --- | --- | --- | --- |
| Semua role | `POST` | `/api/auth/login` | Login |
| `ADMIN` | `POST` | `/api/users` | Buat akun |
| `ADMIN` | `GET` | `/api/users` | Daftar akun |
| `ADMIN` | `GET` | `/api/users/:id_user` | Detail akun |
| `ADMIN` | `PUT` | `/api/users/:id_user` | Ubah akun |
| `ADMIN` | `DELETE` | `/api/users/:id_user` | Nonaktifkan akun |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang` | Buat barang |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang` | Daftar barang |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang/:kode_barang` | Detail barang |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang/:kode_barang` | Ubah nama, kategori, atau stok minimum |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang/:kode_barang` | Nonaktifkan barang |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang-masuk` | Catat barang masuk |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-masuk` | Daftar barang masuk |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-masuk/:id_masuk` | Detail barang masuk |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang-masuk/:id_masuk` | Ubah jumlah atau harga masuk |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang-masuk/:id_masuk` | Nonaktifkan transaksi masuk |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang-keluar` | Catat barang keluar |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-keluar` | Daftar barang keluar |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-keluar/:id_keluar` | Detail barang keluar |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang-keluar/:id_keluar` | Ubah jumlah atau harga keluar |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang-keluar/:id_keluar` | Nonaktifkan transaksi keluar |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/stok` | Laporan stok |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/barang-masuk` | Laporan barang masuk berdasarkan tanggal |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/barang-keluar` | Laporan barang keluar berdasarkan tanggal |

### Contoh body

Buat barang:

```json
{
  "kode_barang": "BRG006",
  "nama_barang": "Contoh Barang",
  "kategori": "Umum",
  "stok_minimum": 5
}
```

Barang baru selalu dimulai dengan stok `0`. Stok tidak dapat diubah langsung melalui endpoint barang; catat barang masuk untuk menambah stok.

Buat transaksi barang masuk:

```json
{
  "kode_barang": "BRG006",
  "jumlah": 10,
  "harga_masuk": 15000
}
```

Buat transaksi barang keluar:

```json
{
  "kode_barang": "BRG006",
  "jumlah": 2,
  "harga_keluar": 20000
}
```

Buat akun (khusus `ADMIN`):

```json
{
  "nama": "Nama Pengguna",
  "username": "pengguna_baru",
  "password": "kata_sandi",
  "role": "PETUGAS"
}
```

Untuk mengubah akun, kirim `nama`, `username`, dan `role`. `password` boleh dikosongkan atau tidak dikirim agar password lama tidak diubah.

### Parameter daftar dan laporan

Daftar barang dan transaksi menerima parameter query `limit` dan `offset`. Default `limit` adalah 50, batas maksimum 200, dan default `offset` adalah 0. Contoh:

```http
GET /api/barang?limit=25&offset=0
```

Laporan transaksi memerlukan kedua tanggal dalam format `YYYY-MM-DD`:

```http
GET /api/laporan/barang-masuk?tanggal_awal=2026-01-01&tanggal_akhir=2026-01-31
```

Gunakan parameter tanggal yang sama untuk `/api/laporan/barang-keluar`. Tanggal awal tidak boleh melewati tanggal akhir.

### Aturan respons dan stok

- Daftar endpoint mengembalikan array JSON; endpoint detail mengembalikan satu objek.
- Penghapusan barang, akun, dan transaksi adalah soft delete/nonaktif; riwayat transaksi dipertahankan.
- Stok keluar tidak boleh melebihi stok tersedia. Penghapusan barang masuk ditolak jika akan membuat stok negatif.
- Error validasi, akses, data tidak ditemukan, duplikasi, dan stok tidak cukup dikembalikan sebagai respons JSON dengan status HTTP yang sesuai.

## Struktur project

```text
src/
  app.js                  # Setup Express dan pemasangan route
  config/databaseRoles.js # Pool MySQL terpisah berdasarkan role
  controllers/            # Handler endpoint
  middleware/             # Autentikasi JWT dan otorisasi role
  routes/                 # Definisi route REST
  utils/db.js             # Pemanggilan stored procedure dan pemetaan error
database/
  install.sql             # Installer seluruh objek database dan data awal
  schema.sql              # Database dan tabel
  procedure*.sql          # Stored procedure dan trigger
  function.sql            # Function validasi bersama dan hash password
  view.sql                # View untuk data dan laporan
  seeder.sql              # Data contoh
  userPrevilage.sql       # Akun database aplikasi dan hak EXECUTE
```

## Alur validasi database

Validasi yang berulang dipusatkan di `database/function.sql` melalui beberapa fungsi sesuai tanggung jawabnya, seperti validasi role, teks wajib, angka, role aplikasi, rentang tanggal, barang aktif, dan stok. Stored procedure memanggil fungsi ini agar aturan yang sama tidak perlu ditulis ulang.

Fungsi-fungsi tersebut hanya memeriksa keadaan dan menolak data yang tidak valid. Trigger `BEFORE` tetap menjalankan pemeriksaan sebelum perubahan disimpan, sedangkan trigger `AFTER` tetap memperbarui stok setelah transaksi barang masuk/keluar berubah. Dengan demikian, validasi dapat digunakan ulang tanpa memindahkan operasi perubahan stok ke fungsi.

## Catatan hasil peninjauan

- Installer saat ini menghapus database bernama `inventory_mbd` sebelum membuatnya ulang; backup data sebelum setup ulang.
- Kredensial akun MySQL aplikasi ditulis langsung di `database/userPrevilage.sql`. Selaraskan dengan `.env` dan ganti sebelum deployment.
- Password aplikasi di-hash memakai SHA-256 tanpa salt. Ini kurang sesuai untuk penyimpanan password produksi; gunakan password hashing khusus seperti Argon2id atau bcrypt sebelum aplikasi dipakai dengan data nyata.
- JWT berlaku 1000 jam. Pertimbangkan masa berlaku lebih pendek dan mekanisme rotasi/revokasi token untuk deployment.
- Prosedur daftar akun menerima `limit` dan `offset`, tetapi query di `database/procedureUsers.sql` belum menerapkan pagination; parameter tersebut tidak membatasi hasil `/api/users`.
- Repository belum menyediakan script test otomatis di `package.json`.

## Script npm

| Perintah | Fungsi |
| --- | --- |
| `npm run dev` | Menjalankan API menggunakan nodemon |
| `npm start` | Menjalankan API menggunakan Node.js |
