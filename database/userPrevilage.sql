
USE inventory_mbd;

DROP USER IF EXISTS 'db_login'@'localhost';
DROP USER IF EXISTS 'db_admin'@'localhost';
DROP USER IF EXISTS 'db_petugas'@'localhost';
DROP USER IF EXISTS 'db_manager'@'localhost';

CREATE USER 'db_login'@'localhost'   IDENTIFIED BY 'login_db123';
CREATE USER 'db_admin'@'localhost'   IDENTIFIED BY 'admin_db123';
CREATE USER 'db_petugas'@'localhost' IDENTIFIED BY 'petugas_db123';
CREATE USER 'db_manager'@'localhost' IDENTIFIED BY 'manager_db123';

-- ===== LOGIN : koneksi sebelum login, hanya boleh login =====
GRANT EXECUTE ON PROCEDURE inventory_mbd.login_user TO 'db_login'@'localhost';

-- ===== ADMIN : CRUD users + CRUD barang/masuk/keluar + semua laporan =====
GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_user            TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_users            TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_user            TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_user              TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_user             TO 'db_admin'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang          TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang           TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang          TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang            TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang           TO 'db_admin'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang_masuk    TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang_masuk     TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang_masuk    TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang_masuk      TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang_masuk     TO 'db_admin'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang_keluar   TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang_keluar    TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang_keluar   TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang_keluar     TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang_keluar    TO 'db_admin'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_stok           TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_barang_masuk   TO 'db_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_barang_keluar  TO 'db_admin'@'localhost';

-- ===== PETUGAS : CRUD barang, barang masuk, barang keluar =====
GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang          TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang           TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang          TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang            TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang           TO 'db_petugas'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang_masuk    TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang_masuk     TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang_masuk    TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang_masuk      TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang_masuk     TO 'db_petugas'@'localhost';

GRANT EXECUTE ON PROCEDURE inventory_mbd.tambah_barang_keluar   TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.lihat_barang_keluar    TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.detail_barang_keluar   TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.ubah_barang_keluar     TO 'db_petugas'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.hapus_barang_keluar    TO 'db_petugas'@'localhost';

-- ===== MANAGER : hanya laporan (stok, barang masuk & keluar per tanggal) =====
GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_stok           TO 'db_manager'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_barang_masuk   TO 'db_manager'@'localhost';
GRANT EXECUTE ON PROCEDURE inventory_mbd.laporan_barang_keluar  TO 'db_manager'@'localhost';

FLUSH PRIVILEGES;

-- Cek hak akses
-- SHOW GRANTS FOR 'db_login'@'localhost';
-- SHOW GRANTS FOR 'db_admin'@'localhost';
-- SHOW GRANTS FOR 'db_petugas'@'localhost';
-- SHOW GRANTS FOR 'db_manager'@'localhost';
