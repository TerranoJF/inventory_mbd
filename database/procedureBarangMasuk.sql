-- CRUD BARANG MASUK (ADMIN, PETUGAS)
-- Create : tambah_barang_masuk
-- Read   : lihat_barang_masuk (daftar), detail_barang_masuk -> membaca view_barang_masuk
-- Update : ubah_barang_masuk  (satu data: jumlah & harga_masuk saja)
-- Delete : hapus_barang_masuk -> SOFT DELETE: is_active = 0, stok dikurangi otomatis
--
-- Aturan:
--   * barang harus AKTIF untuk tambah / ubah / hapus barang masuk
--   * hapus barang masuk hanya boleh jika stok saat ini masih cukup (stok tidak boleh negatif)
--
-- STOK dijaga otomatis oleh TRIGGER. "Jumlah efektif" = jumlah jika is_active = 1, selain itu 0:
--   BEFORE INSERT : barang harus ada dan aktif
--   AFTER  INSERT : stok + jumlah efektif
--   BEFORE UPDATE : kode_barang tidak boleh berubah, stok tidak boleh jadi negatif
--   AFTER  UPDATE : stok + (efektif baru - efektif lama)   -> berlaku untuk ubah jumlah DAN soft delete
--   BEFORE/AFTER DELETE : pengaman bila ada DELETE langsung ke tabel

USE inventory_mbd;

DROP TRIGGER IF EXISTS trg_barang_masuk_before;
DROP TRIGGER IF EXISTS trg_barang_masuk_after;
DROP TRIGGER IF EXISTS trg_barang_masuk_before_update;
DROP TRIGGER IF EXISTS trg_barang_masuk_after_update;
DROP TRIGGER IF EXISTS trg_barang_masuk_before_delete;
DROP TRIGGER IF EXISTS trg_barang_masuk_after_delete;

DROP PROCEDURE IF EXISTS tambah_barang_masuk;
DROP PROCEDURE IF EXISTS lihat_barang_masuk;
DROP PROCEDURE IF EXISTS detail_barang_masuk;
DROP PROCEDURE IF EXISTS ubah_barang_masuk;
DROP PROCEDURE IF EXISTS hapus_barang_masuk;

DELIMITER $$

-- ===================== TRIGGER =====================
CREATE TRIGGER trg_barang_masuk_before
BEFORE INSERT ON barang_masuk
FOR EACH ROW
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;

    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = NEW.kode_barang;

    IF v_aktif IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, tidak dapat dipakai untuk barang masuk';
    END IF;
END$$

CREATE TRIGGER trg_barang_masuk_after
AFTER INSERT ON barang_masuk
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok + IF(NEW.is_active = 1, NEW.jumlah, 0)
    WHERE kode_barang = NEW.kode_barang;
END$$

CREATE TRIGGER trg_barang_masuk_before_update
BEFORE UPDATE ON barang_masuk
FOR EACH ROW
BEGIN
    DECLARE v_stok INT DEFAULT 0;
    DECLARE v_selisih INT DEFAULT 0;

    IF NEW.kode_barang <> OLD.kode_barang THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Kode barang pada barang masuk tidak boleh diubah';
    END IF;

    -- perubahan stok akibat update ini (negatif = stok berkurang)
    SET v_selisih = IF(NEW.is_active = 1, NEW.jumlah, 0) - IF(OLD.is_active = 1, OLD.jumlah, 0);

    IF v_selisih < 0 THEN
        SELECT stok INTO v_stok FROM barang WHERE kode_barang = OLD.kode_barang;

        IF v_stok < (-v_selisih) THEN
            IF NEW.is_active = 0 AND OLD.is_active = 1 THEN
                SIGNAL SQLSTATE '45007'
                SET MESSAGE_TEXT = 'Barang masuk tidak bisa dihapus, stok saat ini lebih kecil dari jumlah masuk';
            ELSE
                SIGNAL SQLSTATE '45007'
                SET MESSAGE_TEXT = 'Jumlah barang masuk tidak bisa diturunkan, stok saat ini tidak mencukupi';
            END IF;
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_barang_masuk_after_update
AFTER UPDATE ON barang_masuk
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok + IF(NEW.is_active = 1, NEW.jumlah, 0) - IF(OLD.is_active = 1, OLD.jumlah, 0)
    WHERE kode_barang = OLD.kode_barang;
END$$

CREATE TRIGGER trg_barang_masuk_before_delete
BEFORE DELETE ON barang_masuk
FOR EACH ROW
BEGIN
    DECLARE v_stok INT DEFAULT 0;

    IF OLD.is_active = 1 THEN
        SELECT stok INTO v_stok FROM barang WHERE kode_barang = OLD.kode_barang;

        IF v_stok < OLD.jumlah THEN
            SIGNAL SQLSTATE '45007'
            SET MESSAGE_TEXT = 'Barang masuk tidak bisa dihapus, stok saat ini lebih kecil dari jumlah masuk';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_barang_masuk_after_delete
AFTER DELETE ON barang_masuk
FOR EACH ROW
BEGIN
    UPDATE barang
    SET stok = stok - IF(OLD.is_active = 1, OLD.jumlah, 0)
    WHERE kode_barang = OLD.kode_barang;
END$$


-- ===================== CREATE =====================
CREATE PROCEDURE tambah_barang_masuk(
    IN p_id_user INT,
    IN p_kode_barang VARCHAR(20),
    IN p_jumlah INT,
    IN p_harga_masuk DECIMAL(15,2)
)
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_id_masuk BIGINT DEFAULT NULL;
    DECLARE v_stok INT DEFAULT NULL;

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

    IF p_jumlah IS NULL OR p_jumlah <= 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Jumlah harus lebih dari 0';
    END IF;

    IF p_harga_masuk IS NULL OR p_harga_masuk < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Harga masuk tidak boleh kosong atau negatif';
    END IF;

    -- kunci baris barang supaya stok konsisten saat ada transaksi bersamaan
    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = p_kode_barang FOR UPDATE;

    IF v_aktif IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, tidak dapat dipakai untuk barang masuk';
    END IF;

    INSERT INTO barang_masuk (kode_barang, id_user, jumlah, harga_masuk)
    VALUES (p_kode_barang, p_id_user, p_jumlah, p_harga_masuk);

    SET v_id_masuk = LAST_INSERT_ID();

    SELECT stok INTO v_stok FROM barang WHERE kode_barang = p_kode_barang;

    COMMIT;

    SELECT v_id_masuk AS id_masuk, p_kode_barang AS kode_barang, v_stok AS stok_sekarang;
END$$

-- ===================== READ (daftar) =====================
CREATE PROCEDURE lihat_barang_masuk(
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
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang masuk';
    END IF;

    SET p_limit  = IF(p_limit IS NULL OR p_limit < 1, 50, LEAST(p_limit, 200));
    SET p_offset = IF(p_offset IS NULL OR p_offset < 0, 0, p_offset);

    SELECT v.id_masuk, v.kode_barang, v.nama_barang, v.id_user, v.nama_user, v.jumlah, v.harga_masuk,
           v.total_harga, v.tanggal_masuk, v.created_at, v.updated_at
    FROM view_barang_masuk v
    JOIN (
        SELECT id_masuk
        FROM barang_masuk
        WHERE is_active = 1
        ORDER BY id_masuk DESC
        LIMIT p_limit OFFSET p_offset
    ) halaman ON halaman.id_masuk = v.id_masuk
    ORDER BY v.id_masuk DESC;

    COMMIT;
END$$

-- ===================== READ =====================
CREATE PROCEDURE detail_barang_masuk(
    IN p_id_user INT,
    IN p_id_masuk BIGINT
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
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang masuk';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM view_barang_masuk WHERE id_masuk = p_id_masuk;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang masuk tidak ditemukan';
    END IF;

    SELECT id_masuk, kode_barang, nama_barang, id_user, nama_user, jumlah, harga_masuk,
           total_harga, tanggal_masuk, created_at, updated_at
    FROM view_barang_masuk
    WHERE id_masuk = p_id_masuk;

    COMMIT;
END$$

-- ===================== UPDATE =====================
CREATE PROCEDURE ubah_barang_masuk(
    IN p_id_user INT,
    IN p_id_masuk BIGINT,
    IN p_jumlah INT,
    IN p_harga_masuk DECIMAL(15,2)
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
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan PETUGAS yang dapat mengelola barang masuk';
    END IF;

    IF p_jumlah IS NULL OR p_jumlah <= 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Jumlah harus lebih dari 0';
    END IF;

    IF p_harga_masuk IS NULL OR p_harga_masuk < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Harga masuk tidak boleh kosong atau negatif';
    END IF;

    SELECT kode_barang INTO v_kode FROM barang_masuk WHERE id_masuk = p_id_masuk AND is_active = 1 FOR UPDATE;

    IF v_kode IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang masuk tidak ditemukan';
    END IF;

    -- kunci baris barang supaya cek stok di trigger aman
    SELECT is_active INTO v_aktif FROM barang WHERE kode_barang = v_kode FOR UPDATE;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, data barang masuk tidak dapat diubah';
    END IF;

    UPDATE barang_masuk
    SET jumlah = p_jumlah,
        harga_masuk = p_harga_masuk
    WHERE id_masuk = p_id_masuk;

    SELECT stok INTO v_stok FROM barang WHERE kode_barang = v_kode;

    COMMIT;

    SELECT p_id_masuk AS id_masuk, v_kode AS kode_barang, v_stok AS stok_sekarang;
END$$

-- ===================== DELETE / SOFT DELETE =====================
CREATE PROCEDURE hapus_barang_masuk(
    IN p_id_user INT,
    IN p_id_masuk BIGINT
)
BEGIN
    DECLARE v_kode VARCHAR(20) DEFAULT NULL;
    DECLARE v_jumlah INT DEFAULT NULL;
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_stok INT DEFAULT NULL;
    DECLARE v_pesan VARCHAR(200) DEFAULT NULL;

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

    SELECT kode_barang, jumlah
    INTO v_kode, v_jumlah
    FROM barang_masuk
    WHERE id_masuk = p_id_masuk AND is_active = 1
    FOR UPDATE;

    IF v_kode IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Data barang masuk tidak ditemukan';
    END IF;

    SELECT is_active, stok INTO v_aktif, v_stok FROM barang WHERE kode_barang = v_kode FOR UPDATE;

    IF v_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = 'Barang sudah dinonaktifkan, data barang masuk tidak dapat dihapus';
    END IF;

    IF v_stok < v_jumlah THEN
        SET v_pesan = CONCAT('Barang masuk tidak bisa dihapus, stok saat ini (', v_stok,
                             ') lebih kecil dari jumlah masuk (', v_jumlah, ')');

        SIGNAL SQLSTATE '45007'
        SET MESSAGE_TEXT = v_pesan;
    END IF;

    UPDATE barang_masuk SET is_active = 0 WHERE id_masuk = p_id_masuk;

    COMMIT;
END$$

DELIMITER ;
