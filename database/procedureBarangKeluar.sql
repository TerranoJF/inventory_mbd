-- CRUD BARANG KELUAR (ADMIN, PETUGAS)
-- Create : tambah_barang_keluar
-- Read   : lihat_barang_keluar (daftar), detail_barang_keluar -> membaca view_barang_keluar
-- Update : ubah_barang_keluar  (satu data: jumlah & harga_keluar saja)
-- Delete : hapus_barang_keluar -> SOFT DELETE: is_active = 0, stok dikembalikan otomatis
--
-- Aturan:
--   * barang harus AKTIF untuk tambah / ubah / hapus barang keluar
--   * menghapus barang keluar hanya MENAMBAH stok kembali, jadi tidak perlu cek kecukupan stok
--
-- STOK dijaga otomatis oleh TRIGGER. "Jumlah efektif" = jumlah jika is_active = 1, selain itu 0:
--   BEFORE INSERT : barang harus ada dan aktif, stok harus cukup
--   AFTER  INSERT : stok - jumlah efektif
--   BEFORE UPDATE : kode_barang tidak boleh berubah, kenaikan pengeluaran harus tersedia di stok
--   AFTER  UPDATE : stok - (efektif baru - efektif lama)   -> berlaku untuk ubah jumlah DAN soft delete
--   AFTER  DELETE : pengaman bila ada DELETE langsung ke tabel

USE inventory_mbd;

DROP TRIGGER IF EXISTS trg_barang_keluar_before;
DROP TRIGGER IF EXISTS trg_barang_keluar_after;
DROP TRIGGER IF EXISTS trg_barang_keluar_before_update;
DROP TRIGGER IF EXISTS trg_barang_keluar_after_update;
DROP TRIGGER IF EXISTS trg_barang_keluar_after_delete;

DROP PROCEDURE IF EXISTS tambah_barang_keluar;
DROP PROCEDURE IF EXISTS proses_barang_keluar;
DROP PROCEDURE IF EXISTS lihat_barang_keluar;
DROP PROCEDURE IF EXISTS detail_barang_keluar;
DROP PROCEDURE IF EXISTS ubah_barang_keluar;
DROP PROCEDURE IF EXISTS hapus_barang_keluar;

DELIMITER $$

-- ===================== TRIGGER =====================
CREATE TRIGGER trg_barang_keluar_before
BEFORE INSERT ON barang_keluar
FOR EACH ROW
BEGIN
    DECLARE v_stok INT DEFAULT NULL;
    DECLARE v_aktif TINYINT DEFAULT NULL;

    SELECT stok, is_active INTO v_stok, v_aktif FROM barang WHERE kode_barang = NEW.kode_barang;

    IF v_stok IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, tidak dapat dipakai untuk barang keluar';
    END IF;

    IF NEW.is_active = 1 AND v_stok < NEW.jumlah THEN
        SIGNAL SQLSTATE '45007'
        SET MESSAGE_TEXT = 'Stok tidak mencukupi';
    END IF;
END$$

CREATE TRIGGER trg_barang_keluar_after
AFTER INSERT ON barang_keluar
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok - IF(NEW.is_active = 1, NEW.jumlah, 0)
    WHERE kode_barang = NEW.kode_barang;
END$$

CREATE TRIGGER trg_barang_keluar_before_update
BEFORE UPDATE ON barang_keluar
FOR EACH ROW
BEGIN
    DECLARE v_stok INT DEFAULT 0;
    DECLARE v_tambahan_keluar INT DEFAULT 0;

    IF NEW.kode_barang <> OLD.kode_barang THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Kode barang pada barang keluar tidak boleh diubah';
    END IF;

    -- tambahan barang yang keluar akibat update ini (positif = stok akan berkurang)
    SET v_tambahan_keluar = IF(NEW.is_active = 1, NEW.jumlah, 0) - IF(OLD.is_active = 1, OLD.jumlah, 0);

    IF v_tambahan_keluar > 0 THEN
        SELECT stok INTO v_stok FROM barang WHERE kode_barang = OLD.kode_barang;

        IF v_stok < v_tambahan_keluar THEN
            SIGNAL SQLSTATE '45007'
            SET MESSAGE_TEXT = 'Stok tidak mencukupi';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_barang_keluar_after_update
AFTER UPDATE ON barang_keluar
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok - IF(NEW.is_active = 1, NEW.jumlah, 0) + IF(OLD.is_active = 1, OLD.jumlah, 0)
    WHERE kode_barang = OLD.kode_barang;
END$$

CREATE TRIGGER trg_barang_keluar_after_delete
AFTER DELETE ON barang_keluar
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok + IF(OLD.is_active = 1, OLD.jumlah, 0)
    WHERE kode_barang = OLD.kode_barang;
END$$

-- ===================== CREATE =====================
CREATE PROCEDURE tambah_barang_keluar(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20),
    IN p_jumlah INT,
    IN p_harga_keluar DECIMAL(15,2)
)
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_id_keluar BIGINT DEFAULT NULL;
    DECLARE v_stok INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang keluar';
    END IF;

    IF p_kode_barang IS NULL OR TRIM(p_kode_barang) = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Kode barang wajib diisi';
    END IF;

    IF p_jumlah IS NULL OR p_jumlah <= 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Jumlah harus lebih dari 0';
    END IF;

    IF p_harga_keluar IS NULL OR p_harga_keluar < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Harga keluar tidak boleh kosong atau negatif';
    END IF;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = p_kode_barang FOR UPDATE;

    IF v_aktif IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, tidak dapat dipakai untuk barang keluar';
    END IF;

    INSERT INTO barang_keluar (kode_barang, id_user, jumlah, harga_keluar)
    VALUES (p_kode_barang, p_id_user, p_jumlah, p_harga_keluar);

    SET v_id_keluar = LAST_INSERT_ID();

    SELECT stok INTO v_stok FROM barang WHERE kode_barang = p_kode_barang;

    COMMIT;

    SELECT v_id_keluar AS id_keluar, p_kode_barang AS kode_barang, v_stok AS stok_sekarang;
END$$

-- ===================== READ (daftar) =====================
CREATE PROCEDURE lihat_barang_keluar(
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
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang keluar';
    END IF;

    SET p_limit  = IF(p_limit IS NULL OR p_limit < 1, 50, LEAST(p_limit, 200));
    SET p_offset = IF(p_offset IS NULL OR p_offset < 0, 0, p_offset);

    SELECT v.id_keluar, v.kode_barang, v.nama_barang, v.id_user, v.nama_user, v.jumlah, v.harga_keluar,
           v.total_harga, v.tanggal_keluar, v.created_at, v.updated_at
    FROM view_barang_keluar v
    JOIN (
        SELECT id_keluar
        FROM barang_keluar
        WHERE is_active = 1
        ORDER BY id_keluar DESC
        LIMIT p_limit OFFSET p_offset
    ) halaman ON halaman.id_keluar = v.id_keluar
    ORDER BY v.id_keluar DESC;

    COMMIT;
END$$

-- ===================== READ =====================
CREATE PROCEDURE detail_barang_keluar(
    IN p_id_user INT,
    IN p_id_keluar BIGINT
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
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang keluar';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM view_barang_keluar WHERE id_keluar = p_id_keluar;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang keluar tidak ditemukan';
    END IF;

    SELECT id_keluar, kode_barang, nama_barang, id_user, nama_user, jumlah, harga_keluar,
           total_harga, tanggal_keluar, created_at, updated_at
    FROM view_barang_keluar
    WHERE id_keluar = p_id_keluar;

    COMMIT;
END$$

-- ===================== UPDATE =====================
CREATE PROCEDURE ubah_barang_keluar(
    IN p_id_user INT,
    IN p_id_keluar BIGINT,
    IN p_jumlah INT,
    IN p_harga_keluar DECIMAL(15,2)
)
BEGIN
    DECLARE v_kode VARCHAR(20) DEFAULT NULL;
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_stok INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang keluar';
    END IF;

    IF p_jumlah IS NULL OR p_jumlah <= 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Jumlah harus lebih dari 0';
    END IF;

    IF p_harga_keluar IS NULL OR p_harga_keluar < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Harga keluar tidak boleh kosong atau negatif';
    END IF;

    SELECT kode_barang INTO v_kode FROM barang_keluar WHERE id_keluar = p_id_keluar AND is_active = 1 FOR UPDATE;

    IF v_kode IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang keluar tidak ditemukan';
    END IF;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = v_kode FOR UPDATE;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, data barang keluar tidak dapat diubah';
    END IF;

    UPDATE barang_keluar
    SET jumlah = p_jumlah,
        harga_keluar = p_harga_keluar
    WHERE id_keluar = p_id_keluar;

    SELECT stok INTO v_stok FROM barang WHERE kode_barang = v_kode;

    COMMIT;

    SELECT p_id_keluar AS id_keluar, v_kode AS kode_barang, v_stok AS stok_sekarang;
END$$

-- ===================== DELETE / SOFT DELETE =====================
CREATE PROCEDURE hapus_barang_keluar(
    IN p_id_user INT,
    IN p_id_keluar BIGINT
)
BEGIN
    DECLARE v_kode VARCHAR(20) DEFAULT NULL;
    DECLARE v_aktif TINYINT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,PETUGAS') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang keluar';
    END IF;

    SELECT kode_barang INTO v_kode FROM barang_keluar WHERE id_keluar = p_id_keluar AND is_active = 1 FOR UPDATE;

    IF v_kode IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang keluar tidak ditemukan';
    END IF;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = v_kode FOR UPDATE;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, data barang keluar tidak dapat dihapus';
    END IF;

    UPDATE barang_keluar SET is_active = 0 WHERE id_keluar = p_id_keluar;

    COMMIT;
END$$

DELIMITER ;
