# Dokumentasi Project Inventory MBD

Dokumen ini menjadi panduan utama untuk memahami project, memasang database dan API, menjelaskan alur JWT dan role, serta menguji endpoint dengan Postman. Seluruh penjelasan mengacu pada implementasi saat ini.

## Daftar isi

- [Ringkasan project](#ringkasan-project)
- [Teknologi dan struktur folder](#teknologi-dan-struktur-folder)
- [Arsitektur dan alur request](#arsitektur-dan-alur-request)
- [Model data](#model-data)
- [Role dan otorisasi](#role-dan-otorisasi)
- [Alur login dan JWT](#alur-login-dan-jwt)
- [Setup dan menjalankan project](#setup-dan-menjalankan-project)
- [Stored procedure, function, view, dan trigger](#stored-procedure-function-view-dan-trigger)
- [Aturan perubahan stok](#aturan-perubahan-stok)
- [Referensi endpoint API](#referensi-endpoint-api)
- [Pengujian menggunakan Postman](#pengujian-menggunakan-postman)
- [Format respons dan penanganan error](#format-respons-dan-penanganan-error)
- [Catatan teknis dan batasan](#catatan-teknis-dan-batasan)
- [Urutan presentasi yang disarankan](#urutan-presentasi-yang-disarankan)

## Ringkasan project

Inventory MBD adalah backend REST API untuk pencatatan barang dan persediaan. Aplikasi dibuat dengan Node.js dan Express, sedangkan penyimpanan data dan sebagian besar aturan bisnis berada di MySQL stored procedure, function, view, dan trigger.

Fitur utama:

- Login pengguna dan token JWT.
- Pengelolaan akun oleh `ADMIN`.
- Pengelolaan data barang oleh `ADMIN` dan `PETUGAS`.
- Pencatatan barang masuk dan barang keluar oleh `ADMIN` dan `PETUGAS`.
- Laporan stok serta laporan transaksi per tanggal oleh `ADMIN` dan `MANAGER`.
- Perhitungan stok otomatis oleh trigger MySQL.
- Pemeriksaan role pada lapisan API dan database; validasi input bisnis terutama dijalankan di database.

Project ini merupakan **backend API**, bukan aplikasi web dengan halaman antarmuka. Pengujian dan demo dapat dilakukan melalui Postman.

## Teknologi dan struktur folder

- **Node.js 18+**: runtime server.
- **Express 5**: HTTP server dan routing.
- **MySQL 8+**: tabel, view, stored procedure, function, dan trigger.
- **mysql2**: koneksi dan pemanggilan stored procedure.
- **jsonwebtoken**: pembuatan dan verifikasi JWT.
- **dotenv**: membaca konfigurasi dari `.env`.
- **nodemon**: menjalankan server development dengan restart otomatis.

```text
src/
  app.js
  config/
    databaseRoles.js
  controllers/
    auth.controller.js
    user.controller.js
    barang.controller.js
    barangMasuk.controller.js
    barangKeluar.controller.js
    laporan.controller.js
  middleware/
    auth.middleware.js
  routes/
    auth.routes.js
    user.routes.js
    barang.routes.js
    barangMasuk.routes.js
    barangKeluar.routes.js
    laporan.routes.js
  utils/
    db.js
database/
  install.sql
  schema.sql
  function.sql
  view.sql
  procedureLogin.sql
  procedureUsers.sql
  procedureBarang.sql
  procedureBarangMasuk.sql
  procedureBarangKeluar.sql
  procedureLaporan.sql
  seeder.sql
  userPrevilage.sql
```

Tanggung jawab lapisan:

1. **Routes** memasang URL, HTTP method, autentikasi, dan pembatasan role.
2. **Controllers** membaca parameter request, memanggil stored procedure, lalu membentuk respons HTTP.
3. **Middleware** memverifikasi JWT, menentukan role pengguna, dan memilih koneksi database.
4. **Utils** membentuk perintah `CALL` dan menerjemahkan error MySQL ke status HTTP.
5. **Database** memvalidasi aturan bisnis, menjalankan transaksi, mengelola stok, dan mengembalikan hasil query.

## Arsitektur dan alur request

```mermaid
flowchart LR
    Client["Postman / Client"] --> Express["Express routes"]
    Express --> Auth["JWT authenticate"]
    Auth --> Authorize["Role authorize"]
    Authorize --> Controller["Controller"]
    Controller --> Pool["MySQL pool per role"]
    Pool --> Procedure["Stored procedure"]
    Procedure --> Functions["Function validasi"]
    Procedure --> Trigger["Trigger transaksi"]
    Trigger --> Tables["Tabel dan stok"]
    Procedure --> Views["View untuk pembacaan/laporan"]
    Views --> Procedure
    Procedure --> Controller
    Controller --> Client
```

Urutan request endpoint yang memerlukan login:

1. Postman mengirim request ke route, misalnya `POST /api/barang-masuk`.
2. `authenticate` membaca `Authorization: Bearer <token>` dan memverifikasi signature serta masa berlaku JWT.
3. Role di dalam token dipakai untuk memilih pool MySQL `ADMIN`, `PETUGAS`, atau `MANAGER`.
4. `authorize(...)` memeriksa apakah role tersebut boleh memakai endpoint.
5. Controller memanggil stored procedure yang sesuai, misalnya `tambah_barang_masuk`.
6. Stored procedure memeriksa role dan input, mengunci data yang perlu dijaga, lalu menjalankan operasi.
7. Trigger berjalan otomatis sebagai bagian dari perubahan tabel transaksi.
8. Hasil atau error dikirim kembali sebagai JSON.

Controller umumnya tidak menjalankan query tabel secara langsung; operasi data dilakukan dengan `CALL nama_procedure(...)`.

## Model data

| Tabel | Kegunaan | Kolom penting |
| --- | --- | --- |
| `users` | Akun dan role pengguna | `id_user`, `nama`, `username`, `password`, `role`, `is_active` |
| `barang` | Informasi barang dan stok saat ini | `kode_barang`, `nama_barang`, `kategori`, `stok`, `stok_minimum`, `is_active` |
| `barang_masuk` | Riwayat penambahan persediaan | `id_masuk`, `kode_barang`, `id_user`, `jumlah`, `harga_masuk`, `tanggal_masuk`, `is_active` |
| `barang_keluar` | Riwayat pengurangan persediaan | `id_keluar`, `kode_barang`, `id_user`, `jumlah`, `harga_keluar`, `tanggal_keluar`, `is_active` |

Relasi:

- Satu barang dapat memiliki banyak transaksi barang masuk dan barang keluar.
- Satu pengguna dapat mencatat banyak transaksi masuk maupun keluar.
- `barang_masuk.kode_barang` dan `barang_keluar.kode_barang` merujuk ke `barang.kode_barang`.
- `barang_masuk.id_user` dan `barang_keluar.id_user` merujuk ke `users.id_user`.
- Penghapusan melalui API umumnya berupa **soft delete** (`is_active = 0`) agar riwayat tetap tersimpan.

View yang digunakan untuk menyajikan data:

- `view_users`: daftar akun aktif tanpa kolom password.
- `view_barang`: barang aktif dengan status `AMAN` atau `PERLU RESTOCK`.
- `view_barang_masuk` dan `view_barang_keluar`: transaksi aktif beserta nama barang, nama pengguna, dan total harga.
- `view_laporan_stok`: data stok aktif untuk laporan.

## Role dan otorisasi

Role aplikasi disimpan pada kolom `users.role` dan dimasukkan sebagai claim ke JWT.

| Role | Akun | Barang | Barang masuk/keluar | Laporan |
| --- | --- | --- | --- | --- |
| `ADMIN` | CRUD | CRUD | CRUD | Semua laporan |
| `PETUGAS` | Tidak boleh | CRUD | CRUD | Tidak boleh |
| `MANAGER` | Tidak boleh | Tidak boleh | Tidak boleh | Semua laporan |

Login tersedia untuk ketiga role. Hak akses dicek pada dua lapisan:

1. **API**: `authenticate` dan `authorize(...)` menjaga route.
2. **Database**: `assert_role(...)` memeriksa role lagi di stored procedure.

Koneksi MySQL juga dipisah berdasarkan peran. Pool `LOGIN` hanya digunakan sebelum login; pool setelah login dipilih sesuai claim `role` pada JWT. Hak akun database dibatasi dengan grant `EXECUTE` pada stored procedure yang sesuai di `database/userPrevilage.sql`.

## Alur login dan JWT

1. Client mengirim `POST /api/auth/login` berisi `username` dan `password`.
2. API memanggil stored procedure `login_user` melalui pool `LOGIN`.
3. Database memvalidasi input, mencari akun aktif, dan membandingkan `SHA2(password, 256)`.
4. Database mengembalikan `id_user`, nama, username, dan role. Password tidak dikembalikan.
5. API menandatangani JWT yang memuat `id_user` dan `role`.
6. Client mengirim token pada request berikutnya dengan header:

   ```http
   Authorization: Bearer <token>
   ```

Token saat ini berlaku **1000 jam**. Aplikasi memverifikasi token pada setiap request; mekanisme refresh token atau pencabutan token belum tersedia. Stored procedure tetap memeriksa status akun aktif saat menjalankan operasi.

## Setup dan menjalankan project

### Persyaratan

- Node.js 18 atau lebih baru dan npm.
- MySQL 8+ dengan dukungan stored procedure, function, view, trigger, dan `SIGNAL SQLSTATE`.
- Akses administrator MySQL untuk membuat database, function, procedure, trigger, view, user, dan grant.

### 1. Pasang package Node.js

Dari direktori root project:

```powershell
npm install
```

### 2. Siapkan `.env`

File contoh bernama `.env example`. Jika `.env` belum ada:

```powershell
Copy-Item ".env example" .env
```

Atur nilai variabel berikut di `.env`:

| Variabel | Kegunaan |
| --- | --- |
| `PORT` | Port API; default `3000` |
| `DB_HOST`, `DB_PORT` | Host dan port MySQL |
| `DB_NAME` | Database aplikasi; skema saat ini memakai nama `inventory_mbd` |
| `JWT_SECRET` | Secret untuk menandatangani JWT; gunakan nilai acak yang kuat |
| `DB_LOGIN_USER`, `DB_LOGIN_PASSWORD` | Akun database untuk login |
| `DB_ADMIN_USER`, `DB_ADMIN_PASSWORD` | Akun database bagi role aplikasi `ADMIN` |
| `DB_PETUGAS_USER`, `DB_PETUGAS_PASSWORD` | Akun database bagi role aplikasi `PETUGAS` |
| `DB_MANAGER_USER`, `DB_MANAGER_PASSWORD` | Akun database bagi role aplikasi `MANAGER` |
| `DB_USER`, `DB_PASSWORD` | Ada di file contoh, tetapi saat ini tidak digunakan oleh kode koneksi aplikasi |

Nama dan password akun MySQL dibuat di `database/userPrevilage.sql`; nilainya harus cocok dengan variabel role di `.env`. Jika mengganti kredensial atau host, ubah skrip SQL dan `.env` bersama-sama. Jangan commit `.env` atau menggunakan kredensial demo untuk deployment.

### 3. Buat objek database

> **Peringatan penting:** `database/schema.sql` menjalankan `DROP DATABASE IF EXISTS inventory_mbd`. Menjalankan installer akan menghapus database `inventory_mbd` lama beserta datanya. Backup dahulu dan jangan gunakan installer ini untuk reset database produksi.

`install.sql` menggunakan perintah `SOURCE` relatif terhadap direktori kerja MySQL client. Pada Windows, buka Command Prompt:

```cmd
cd /d C:\laragon\www\inventory_mbd\database
mysql -u root -p
```

Di prompt MySQL jalankan:

```sql
SOURCE install.sql;
```

Urutan instalasi:

1. Buat ulang database dan tabel.
2. Buat function validasi dan hash password.
3. Buat view.
4. Buat stored procedure dan trigger.
5. Masukkan data demo dari `seeder.sql`.
6. Buat akun database dan grant dari `userPrevilage.sql`.

Seeder menyediakan pengguna demo dengan username `admin`, `petugas`, dan `manager`, serta data barang contoh. Password demo ditetapkan pada `database/seeder.sql`; gunakan hanya untuk pengujian lokal dan ganti sebelum penggunaan nyata.

### 4. Jalankan server

Mode development:

```powershell
npm run dev
```

Mode normal:

```powershell
npm start
```

Server default berjalan di `http://localhost:3000`. Cek server:

```http
GET /
```

Respons:

```json
{
  "message": "API inventory_mbd MBD berjalan"
}
```

## Stored procedure, function, view, dan trigger

### Stored procedure

| Kelompok | Procedure | Tugas |
| --- | --- | --- |
| Login | `login_user` | Validasi username/password dan mengembalikan identitas pengguna |
| Akun | `tambah_user`, `lihat_users`, `detail_user`, `ubah_user`, `hapus_user` | CRUD akun oleh `ADMIN` |
| Barang | `tambah_barang`, `lihat_barang`, `detail_barang`, `ubah_barang`, `hapus_barang` | CRUD barang; stok barang baru dimulai dari 0 |
| Barang | `check_barang` | Pemeriksaan role dan status barang; bukan endpoint HTTP |
| Barang masuk | `tambah_barang_masuk`, `lihat_barang_masuk`, `detail_barang_masuk`, `ubah_barang_masuk`, `hapus_barang_masuk` | CRUD transaksi barang masuk |
| Barang keluar | `tambah_barang_keluar`, `lihat_barang_keluar`, `detail_barang_keluar`, `ubah_barang_keluar`, `hapus_barang_keluar` | CRUD transaksi barang keluar |
| Laporan | `laporan_stok`, `laporan_barang_masuk`, `laporan_barang_keluar` | Data laporan bagi `ADMIN` dan `MANAGER` |

Procedure daftar, detail, dan laporan membaca view yang sesuai agar password tidak ikut dikembalikan dan data gabungan dapat disajikan. Procedure create, update, dan delete menjalankan perubahan pada tabel.

### Function validasi

Function bersama berada di `database/function.sql`:

| Function | Tugas |
| --- | --- |
| `check_role` | Mengembalikan hasil pengecekan role pengguna yang masih aktif |
| `assert_role` | Menolak role yang tidak sesuai dengan SQLSTATE `45003` |
| `assert_required_text` | Menolak teks kosong |
| `assert_positive` | Menolak angka kosong atau tidak lebih dari nol |
| `assert_nonnegative` | Menolak angka kosong atau negatif |
| `assert_app_role` | Memastikan role akun adalah `ADMIN`, `PETUGAS`, atau `MANAGER` |
| `assert_date_range` | Memeriksa kedua tanggal tersedia dan tanggal awal tidak melewati tanggal akhir |
| `assert_barang_status` | Memeriksa status barang yang telah dibaca/dikunci |
| `assert_active_barang` | Membaca dan memeriksa keberadaan serta status aktif barang |
| `assert_stock_available` | Memastikan stok mencukupi untuk perubahan stok yang akan mengurangi stok |
| `hash_password` | Menghasilkan hash SHA-256 password sesuai implementasi saat ini |

Function validasi hanya memeriksa data dan menghentikan proses dengan `SIGNAL` ketika aturan gagal. Perubahan data dan transaksi tetap dijalankan oleh stored procedure atau trigger yang bertanggung jawab.

### Trigger dan waktu eksekusi

Trigger dijalankan otomatis oleh MySQL saat tabel transaksi berubah, termasuk bila perubahan dilakukan selain lewat API.

| Tabel/peristiwa | Trigger | Tujuan |
| --- | --- | --- |
| `barang_masuk` sebelum insert | `trg_barang_masuk_before` | Memastikan barang ada dan aktif |
| `barang_masuk` setelah insert | `trg_barang_masuk_after` | Menambah stok sesuai jumlah aktif |
| `barang_masuk` sebelum update | `trg_barang_masuk_before_update` | Melarang perubahan kode barang dan mencegah stok menjadi negatif |
| `barang_masuk` setelah update | `trg_barang_masuk_after_update` | Menyesuaikan stok dengan selisih jumlah efektif lama dan baru |
| `barang_masuk` sebelum delete fisik | `trg_barang_masuk_before_delete` | Memastikan stok cukup untuk mengurangi transaksi aktif |
| `barang_masuk` setelah delete fisik | `trg_barang_masuk_after_delete` | Mengurangi stok dari transaksi aktif yang dihapus |
| `barang_keluar` sebelum insert | `trg_barang_keluar_before` | Memastikan barang aktif dan stok mencukupi |
| `barang_keluar` setelah insert | `trg_barang_keluar_after` | Mengurangi stok sesuai jumlah transaksi aktif |
| `barang_keluar` sebelum update | `trg_barang_keluar_before_update` | Melarang perubahan kode barang dan memeriksa tambahan pengeluaran |
| `barang_keluar` setelah update | `trg_barang_keluar_after_update` | Menyesuaikan stok dengan selisih jumlah efektif |
| `barang_keluar` setelah delete fisik | `trg_barang_keluar_after_delete` | Mengembalikan stok dari transaksi aktif yang dihapus |

Trigger `BEFORE` adalah tempat pemeriksaan sebelum perubahan; trigger `AFTER` menjalankan penyesuaian stok setelah perubahan tabel. Dalam operasi melalui API, stored procedure juga membungkus operasi transaksi dan mengunci baris barang dengan `FOR UPDATE` sebelum perubahan stok yang bersamaan.

## Aturan perubahan stok

Untuk transaksi, **jumlah efektif** adalah nilai `jumlah` jika `is_active = 1`, dan `0` jika transaksi tidak aktif.

| Operasi tabel | Barang masuk | Barang keluar |
| --- | --- | --- |
| Insert | `stok += jumlah efektif baru` | `stok -= jumlah efektif baru` |
| Update | `stok += efektif baru - efektif lama` | `stok -= efektif baru - efektif lama` |
| Delete fisik | `stok -= jumlah efektif lama` | `stok += jumlah efektif lama` |

Endpoint `DELETE` tidak menghapus row secara fisik. Procedure mengubah `is_active` menjadi `0`; trigger `AFTER UPDATE` lalu menerapkan selisih stok. Riwayat transaksi tetap ada, tetapi tidak muncul pada view/daftar transaksi aktif.

Contoh alur:

1. Stok awal barang: `20`.
2. Catat barang masuk `5` → stok menjadi `25`.
3. Catat barang keluar `3` → stok menjadi `22`.
4. Nonaktifkan transaksi keluar `3` → stok kembali menjadi `25`.
5. Barang keluar ditolak jika jumlahnya melebihi stok tersedia.
6. Barang masuk tidak dapat dihapus/nonaktifkan jika pengurangan akan membuat stok negatif.

## Referensi endpoint API

Base URL lokal: `http://localhost:3000`. Request dengan body memakai `Content-Type: application/json`. Endpoint selain login memerlukan JWT.

| Role | Method | Path | Body/parameter |
| --- | --- | --- | --- |
| Semua role | `POST` | `/api/auth/login` | `username`, `password` |
| `ADMIN` | `POST` | `/api/users` | `nama`, `username`, `password`, `role` |
| `ADMIN` | `GET` | `/api/users` | Tidak ada |
| `ADMIN` | `GET` | `/api/users/:id_user` | ID pada path |
| `ADMIN` | `PUT` | `/api/users/:id_user` | `nama`, `username`, `role`, opsional `password` |
| `ADMIN` | `DELETE` | `/api/users/:id_user` | ID pada path; akun sendiri tidak dapat dihapus |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang` | `kode_barang`, `nama_barang`, `kategori`, opsional `stok_minimum` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang` | Query `limit`, `offset` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang/:kode_barang` | Kode barang pada path |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang/:kode_barang` | `nama_barang`, `kategori`, `stok_minimum` |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang/:kode_barang` | Kode barang pada path; soft delete |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang-masuk` | `kode_barang`, `jumlah`, `harga_masuk` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-masuk` | Query `limit`, `offset` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-masuk/:id_masuk` | ID pada path |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang-masuk/:id_masuk` | `jumlah`, `harga_masuk` |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang-masuk/:id_masuk` | ID pada path; soft delete |
| `ADMIN`, `PETUGAS` | `POST` | `/api/barang-keluar` | `kode_barang`, `jumlah`, `harga_keluar` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-keluar` | Query `limit`, `offset` |
| `ADMIN`, `PETUGAS` | `GET` | `/api/barang-keluar/:id_keluar` | ID pada path |
| `ADMIN`, `PETUGAS` | `PUT` | `/api/barang-keluar/:id_keluar` | `jumlah`, `harga_keluar` |
| `ADMIN`, `PETUGAS` | `DELETE` | `/api/barang-keluar/:id_keluar` | ID pada path; soft delete |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/stok` | Tidak ada |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/barang-masuk` | `tanggal_awal`, `tanggal_akhir` |
| `ADMIN`, `MANAGER` | `GET` | `/api/laporan/barang-keluar` | `tanggal_awal`, `tanggal_akhir` |

Contoh body:

**Login**

```json
{
  "username": "admin",
  "password": "<password demo dari database/seeder.sql>"
}
```

**Tambah barang**

```json
{
  "kode_barang": "DEMO001",
  "nama_barang": "Barang Demo",
  "kategori": "Umum",
  "stok_minimum": 5
}
```

Barang baru lewat procedure dimulai dengan stok `0`. Jangan mengubah stok lewat endpoint `PUT /api/barang`; gunakan transaksi barang masuk/keluar.

**Catat barang masuk**

```json
{
  "kode_barang": "DEMO001",
  "jumlah": 10,
  "harga_masuk": 15000
}
```

**Catat barang keluar**

```json
{
  "kode_barang": "DEMO001",
  "jumlah": 2,
  "harga_keluar": 20000
}
```

**Tambah akun (`ADMIN`)**

```json
{
  "nama": "Petugas Demo",
  "username": "petugas_demo",
  "password": "ganti-dengan-password-demo",
  "role": "PETUGAS"
}
```

Saat mengubah akun, `nama`, `username`, dan `role` tetap harus dikirim. Kosongkan atau hilangkan `password` jika password lama tidak ingin diubah.

Daftar barang dan transaksi memakai pagination: `limit` default `50`, maksimum `200`, `offset` default `0`. Contoh:

```http
GET /api/barang?limit=25&offset=0
```

Rentang laporan memakai format `YYYY-MM-DD`:

```http
GET /api/laporan/barang-masuk?tanggal_awal=2026-01-01&tanggal_akhir=2026-01-31
```

Tanggal awal dan akhir wajib diisi; tanggal awal tidak boleh lebih besar dari tanggal akhir. Batas akhir laporan mencakup semua jam pada tanggal tersebut.

## Pengujian menggunakan Postman

### Persiapan environment

1. Buat environment baru di Postman, misalnya `Inventory MBD - Local`.
2. Tambahkan variabel:

   | Variable | Initial/current value |
   | --- | --- |
   | `base_url` | `http://localhost:3000` |
   | `token` | kosong sebelum login |
   | `kode_barang` | `DEMO001` |
   | `id_masuk` | diisi dari respons create barang masuk |
   | `id_keluar` | diisi dari respons create barang keluar |
   | `tanggal_awal` | tanggal awal pengujian, format `YYYY-MM-DD` |
   | `tanggal_akhir` | tanggal akhir pengujian, format `YYYY-MM-DD` |

3. Buat collection, misalnya `Inventory MBD`.
4. Pada tab **Authorization** collection, pilih **Bearer Token** dan isi `{{token}}`. Atur request login menjadi **No Auth**.
5. Untuk request dengan body, pilih **Body → raw → JSON**.

### Simpan token otomatis dari respons login

Request login:

```http
POST {{base_url}}/api/auth/login
```

Body:

```json
{
  "username": "admin",
  "password": "<password demo dari database/seeder.sql>"
}
```

Pada tab **Scripts → Post-response** request login, tambahkan:

```javascript
pm.test("Login berhasil", function () {
    pm.response.to.have.status(200);
});

const body = pm.response.json();
pm.environment.set("token", body.token);
pm.environment.set("id_user", body.user.id_user);
pm.environment.set("role", body.user.role);
```

Setelah request login sukses, request yang menggunakan Authorization collection otomatis menggunakan token tersebut.

### Urutan demo end-to-end

#### A. Pastikan API hidup

```http
GET {{base_url}}/
```

Hasil yang diharapkan: HTTP `200` dan pesan API berjalan.

#### B. Login sebagai `ADMIN`

```http
POST {{base_url}}/api/auth/login
```

Hasil: HTTP `200`, respons berisi `token` dan data pengguna. Token disimpan ke environment.

#### C. Buat barang baru

```http
POST {{base_url}}/api/barang
Authorization: Bearer {{token}}
Content-Type: application/json
```

```json
{
  "kode_barang": "{{kode_barang}}",
  "nama_barang": "Barang Presentasi",
  "kategori": "Demo",
  "stok_minimum": 3
}
```

Hasil: HTTP `201`; stok awal barang adalah `0`. Pastikan kode barang belum pernah digunakan, termasuk oleh barang yang telah dinonaktifkan.

#### D. Catat barang masuk

```http
POST {{base_url}}/api/barang-masuk
```

```json
{
  "kode_barang": "{{kode_barang}}",
  "jumlah": 10,
  "harga_masuk": 15000
}
```

Hasil: HTTP `201`; respons berisi ID transaksi dan stok setelah transaksi. Trigger AFTER INSERT menambahkan stok.

Pada **Scripts → Post-response** request tersebut, simpan ID transaksi:

```javascript
const body = pm.response.json();
pm.environment.set("id_masuk", body.data.id_masuk);
```

#### E. Periksa stok barang

```http
GET {{base_url}}/api/barang/{{kode_barang}}
```

Hasil: stok menjadi `10`. Respons detail merupakan objek barang, bukan array.

#### F. Catat barang keluar

```http
POST {{base_url}}/api/barang-keluar
```

```json
{
  "kode_barang": "{{kode_barang}}",
  "jumlah": 2,
  "harga_keluar": 20000
}
```

Hasil: HTTP `201`; stok menjadi `8` karena trigger mengurangi jumlah barang keluar.

Simpan ID transaksi keluar dengan script Post-response berikut:

```javascript
const body = pm.response.json();
pm.environment.set("id_keluar", body.data.id_keluar);
```

#### G. Uji batas stok

Kirim barang keluar dengan jumlah lebih besar daripada stok yang tersedia, misalnya `999`.

Hasil yang diharapkan: HTTP `409`, pesan stok tidak mencukupi, dan stok barang tetap `8`.

#### H. Tampilkan laporan

```http
GET {{base_url}}/api/laporan/stok
```

Laporan transaksi:

```http
GET {{base_url}}/api/laporan/barang-masuk?tanggal_awal={{tanggal_awal}}&tanggal_akhir={{tanggal_akhir}}
```

```http
GET {{base_url}}/api/laporan/barang-keluar?tanggal_awal={{tanggal_awal}}&tanggal_akhir={{tanggal_akhir}}
```

Hasil: HTTP `200` dan array record laporan. Untuk demo tanggal, isi environment Postman dengan tanggal transaksi yang dibuat.

#### I. Tunjukkan update dan soft delete transaksi

Ubah jumlah transaksi keluar:

```http
PUT {{base_url}}/api/barang-keluar/{{id_keluar}}
```

```json
{
  "jumlah": 3,
  "harga_keluar": 20000
}
```

Trigger BEFORE UPDATE memeriksa tambahan pengeluaran; trigger AFTER UPDATE menyesuaikan stok berdasarkan selisih jumlah.

Nonaktifkan transaksi keluar yang dibuat untuk demo:

```http
DELETE {{base_url}}/api/barang-keluar/{{id_keluar}}
```

Hasil yang diharapkan: HTTP `200`, transaksi menjadi tidak aktif, dan stok yang sebelumnya dikurangi dikembalikan. Setelah itu, bila stok mencukupi, coba:

```http
DELETE {{base_url}}/api/barang-masuk/{{id_masuk}}
```

Transaksi masuk juga dinonaktifkan dan stok dikurangi sebesar jumlah masuknya. Gunakan barang khusus demo karena rangkaian ini mengubah data.

#### J. Tunjukkan pembatasan role

Login sebagai `PETUGAS`, lalu coba:

- `GET /api/barang` → diizinkan.
- `GET /api/users` → ditolak, HTTP `403`.
- `GET /api/laporan/stok` → ditolak, HTTP `403`.

Login sebagai `MANAGER`, lalu coba:

- `GET /api/laporan/stok` → diizinkan.
- `GET /api/barang` → ditolak, HTTP `403`.
- `GET /api/users` → ditolak, HTTP `403`.

Setelah berganti pengguna, jalankan request login role tersebut untuk mengganti `{{token}}`.

### Bentuk umum respons

Respons sukses login:

```json
{
  "message": "Login berhasil",
  "token": "<jwt>",
  "user": {
    "id_user": 1,
    "nama": "Administrator",
    "username": "admin",
    "role": "ADMIN"
  }
}
```

Respons sukses buat barang:

```json
{
  "message": "Barang berhasil ditambahkan",
  "data": {
    "kode_barang": "DEMO001"
  }
}
```

Respons sukses validasi atau autentikasi umumnya berbentuk JSON dengan properti `message`. Endpoint list dan laporan mengembalikan array; endpoint detail mengembalikan satu objek.

## Format respons dan penanganan error

| Kondisi | HTTP | SQLSTATE / sumber |
| --- | --- | --- |
| Login gagal / token tidak valid | `401` | `45001` atau middleware JWT |
| Token tidak ditemukan | `401` | Middleware JWT |
| Role tidak berhak | `403` | `45003` atau middleware route |
| Input tidak valid | `400` | `45004` |
| Data tidak ditemukan | `404` | `45005` |
| Data duplikat | `409` | `45006` |
| Stok tidak mencukupi | `409` | `45007` |
| Barang induk nonaktif | `409` | `45008` |
| Input MySQL salah format | `400` | Beberapa MySQL errno yang dipetakan |
| Error tak terduga | `500` | Pesan umum; detail error dicatat di server |

Contoh error:

```json
{
  "message": "Stok tidak mencukupi"
}
```

## Catatan teknis dan batasan

- `database/schema.sql` menghapus database `inventory_mbd` sebelum membuatnya kembali. Hindari menjalankan installer pada database yang berisi data penting.
- Akun dan password koneksi MySQL didefinisikan di `database/userPrevilage.sql`; cocokkan dengan `.env` dan ganti untuk deployment.
- Password aplikasi saat ini memakai SHA-256 tanpa salt. Ini bukan pilihan yang disarankan untuk penyimpanan password produksi.
- JWT berlaku 1000 jam dan belum memiliki mekanisme perpanjangan atau pencabutan token.
- Route `GET /api/users` meneruskan `limit` dan `offset`, tetapi procedure `lihat_users` saat ini belum menerapkan pagination.
- Package scripts yang tersedia adalah `npm start` dan `npm run dev`; `package.json` belum menyediakan script test otomatis.
- Aplikasi tidak menyediakan Postman collection; langkah dan contoh request di dokumen ini dapat dibuat langsung di Postman.

## Urutan presentasi yang disarankan

1. Jelaskan arsitektur: client/Postman → Express → middleware → controller → stored procedure → trigger/view → MySQL.
2. Tunjukkan tabel dan relasi `users`, `barang`, `barang_masuk`, dan `barang_keluar`.
3. Login melalui Postman, lalu jelaskan JWT berisi ID pengguna dan role.
4. Tunjukkan perbedaan izin `ADMIN`, `PETUGAS`, dan `MANAGER`.
5. Buat barang dan jelaskan bahwa stok awal `0`.
6. Catat barang masuk; tunjukkan trigger AFTER INSERT yang menambah stok.
7. Catat barang keluar; tunjukkan trigger BEFORE yang memeriksa stok lalu AFTER yang mengurangi stok.
8. Coba jumlah keluar melebihi stok; tunjukkan penolakan `409` dan stok tetap.
9. Tunjukkan laporan dan soft delete transaksi untuk menjelaskan riwayat serta penyesuaian stok.
10. Tutup dengan validasi bersama melalui function dan penjelasan bahwa function memeriksa keadaan, sedangkan trigger AFTER/procedure melakukan perubahan data.

