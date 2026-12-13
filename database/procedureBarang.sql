-- CRUD BARANG (ADMIN, PETUGAS)
-- Create : tambah_barang   (stok awal selalu 0, stok berubah lewat barang masuk/keluar)
-- Read   : lihat_barang (daftar), detail_barang  -> membaca view_barang
-- Update : ubah_barang  (satu data, stok TIDAK bisa diubah langsung)
-- Delete : hapus_barang -> SOFT DELETE: is_active = 0, riwayat transaksi tetap ada
USE inventory_mbd;

DROP PROCEDURE IF EXISTS tambah_barang;
DROP PROCEDURE IF EXISTS lihat_barang;
DROP PROCEDURE IF EXISTS detail_barang;
DROP PROCEDURE IF EXISTS ubah_barang;
DROP PROCEDURE IF EXISTS hapus_barang;

DELIMITER $$


-- ===================== check =====================
-- bisa di pakai sebelum mau input barang masuk atau barang keluar 
CREATE PROCEDURE check_barang(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20)
)
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang masuk';
    END IF;

     IF p_kode_barang IS NULL OR TRIM(p_kode_barang) = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Kode barang wajib diisi';
    END IF;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = p_kode_barang;

    IF v_aktif IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan';
    END IF;

    COMMIT;

END$$


-- ===================== CREATE =====================
CREATE PROCEDURE tambah_barang(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20),
    IN p_nama_barang VARCHAR(100),
    IN p_kategori VARCHAR(50),
    IN p_stok_minimum INT
)
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_pesan VARCHAR(100) DEFAULT NULL;

    -- kode_barang sudah ada (PRIMARY KEY)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45006'
        SET MESSAGE_TEXT = 'Kode barang sudah terdaftar';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang';
    END IF;

    IF p_kode_barang IS NULL OR TRIM(p_kode_barang) = ''
       OR p_nama_barang IS NULL OR TRIM(p_nama_barang) = ''
       OR p_kategori IS NULL OR TRIM(p_kategori) = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Kode barang, nama barang, dan kategori wajib diisi';
    END IF;

    IF COALESCE(p_stok_minimum, 0) < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Stok minimum tidak boleh negatif';
    END IF;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = TRIM(p_kode_barang);

    IF v_aktif IS NOT NULL THEN
        SET v_pesan = IF(v_aktif = 0,
                         'Kode barang sudah dipakai oleh barang yang telah dinonaktifkan',
                         'Kode barang sudah terdaftar');

        SIGNAL SQLSTATE '45006'
        SET MESSAGE_TEXT = v_pesan;
    END IF;

    INSERT INTO barang (kode_barang, nama_barang, kategori, stok, stok_minimum)
    VALUES (TRIM(p_kode_barang), TRIM(p_nama_barang), TRIM(p_kategori), 0, COALESCE(p_stok_minimum, 0));

    COMMIT;
END$$

-- ===================== READ (daftar) =====================
CREATE PROCEDURE lihat_barang(
    IN p_id_user INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang';
    END IF;

    SET p_limit  = IF(p_limit IS NULL OR p_limit < 1, 50, LEAST(p_limit, 200));
    SET p_offset = IF(p_offset IS NULL OR p_offset < 0, 0, p_offset);

    SELECT kode_barang, nama_barang, kategori, stok, stok_minimum, status_stok, created_at, updated_at
    FROM view_barang
    ORDER BY kode_barang
    LIMIT p_limit OFFSET p_offset;

    COMMIT;
END$$

-- ===================== READ =====================
CREATE PROCEDURE detail_barang(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20)
)
BEGIN
    DECLARE v_ada INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM view_barang WHERE kode_barang = p_kode_barang;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    SELECT kode_barang, nama_barang, kategori, stok, stok_minimum, status_stok, created_at, updated_at
    FROM view_barang
    WHERE kode_barang = p_kode_barang;

    COMMIT;
END$$

-- ===================== UPDATE =====================
CREATE PROCEDURE ubah_barang(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20),
    IN p_nama_barang VARCHAR(100),
    IN p_kategori VARCHAR(50),
    IN p_stok_minimum INT
)
BEGIN
    DECLARE v_ada INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang';
    END IF;

    IF p_nama_barang IS NULL OR TRIM(p_nama_barang) = ''
       OR p_kategori IS NULL OR TRIM(p_kategori) = ''
       OR p_stok_minimum IS NULL OR p_stok_minimum < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Nama, kategori, dan stok minimum (>= 0) wajib diisi';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM barang WHERE kode_barang = p_kode_barang AND is_active = 1 FOR UPDATE;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;
 
    UPDATE barang
    SET nama_barang = TRIM(p_nama_barang),
        kategori = TRIM(p_kategori),
        stok_minimum = p_stok_minimum
    WHERE kode_barang = p_kode_barang;

    COMMIT;
END$$

-- ===================== DELETE / SOFT DELETE =====================
CREATE PROCEDURE hapus_barang(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20)
)
BEGIN
    DECLARE v_ada INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM barang WHERE kode_barang = p_kode_barang AND is_active = 1 FOR UPDATE;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    UPDATE barang SET is_active = 0 WHERE kode_barang = p_kode_barang;

    COMMIT;
END$$

DELIMITER ;
