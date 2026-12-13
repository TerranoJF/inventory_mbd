USE inventory_mbd;

DROP PROCEDURE IF EXISTS tambah_user;
DROP PROCEDURE IF EXISTS lihat_users;
DROP PROCEDURE IF EXISTS detail_user;
DROP PROCEDURE IF EXISTS ubah_user;
DROP PROCEDURE IF EXISTS hapus_user;

DELIMITER $$

-- ===================== CREATE =====================
CREATE PROCEDURE tambah_user(
    IN p_id_user INT,
    IN p_nama VARCHAR(100),
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_role VARCHAR(20)
)
BEGIN
    DECLARE v_id_baru INT DEFAULT NULL;
    DECLARE v_aktif TINYINT DEFAULT NULL;
    DECLARE v_pesan VARCHAR(100) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45006'
        SET MESSAGE_TEXT = 'Username sudah digunakan';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN yang dapat mengelola akun';
    END IF;

    IF p_nama IS NULL OR TRIM(p_nama) = ''
       OR p_username IS NULL OR TRIM(p_username) = ''
       OR p_password IS NULL OR p_password = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Nama, username, dan password wajib diisi';
    END IF;

    IF p_role IS NULL OR p_role NOT IN ('ADMIN', 'PETUGAS', 'MANAGER') THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Role harus ADMIN, PETUGAS, atau MANAGER';
    END IF;

    SELECT is_active INTO v_aktif FROM users WHERE username = TRIM(p_username);

    IF v_aktif IS NOT NULL THEN
        SET v_pesan = IF(v_aktif = 0,
                         'Username sudah dipakai oleh akun yang telah dinonaktifkan',
                         'Username sudah digunakan');

        SIGNAL SQLSTATE '45006'
        SET MESSAGE_TEXT = v_pesan;
    END IF;

    INSERT INTO users (nama, username, password, role)
    VALUES (TRIM(p_nama), TRIM(p_username), hash_password(p_password), p_role);

    SET v_id_baru = LAST_INSERT_ID();

    COMMIT;

    SELECT v_id_baru AS id_user;
END$$

-- ===================== READ (daftar) =====================
CREATE PROCEDURE lihat_users(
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

    IF check_role(p_id_user, 'ADMIN') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN yang dapat mengelola akun';
    END IF;

    SELECT id_user, nama, username, role, created_at
    FROM view_users
    ORDER BY id_user;

    COMMIT;
END$$

-- ===================== READ =====================
CREATE PROCEDURE detail_user(
    IN p_id_user INT,
    IN p_id_target INT
)
BEGIN
    DECLARE v_ada INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN yang dapat mengelola akun';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM view_users WHERE id_user = p_id_target;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'User tidak ditemukan';
    END IF;

    SELECT id_user, nama, username, role, created_at
    FROM view_users
    WHERE id_user = p_id_target;

    COMMIT;
END$$

-- ===================== UPDATE =====================
CREATE PROCEDURE ubah_user(
    IN p_id_user INT,
    IN p_id_target INT,
    IN p_nama VARCHAR(100),
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_role VARCHAR(20)
)
BEGIN
    DECLARE v_role_lama VARCHAR(20) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45006'
        SET MESSAGE_TEXT = 'Username sudah digunakan';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN yang dapat mengelola akun';
    END IF;

    IF p_nama IS NULL OR TRIM(p_nama) = ''
       OR p_username IS NULL OR TRIM(p_username) = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Nama dan username wajib diisi';
    END IF;

    IF p_role IS NULL OR p_role NOT IN ('ADMIN', 'PETUGAS', 'MANAGER') THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Role harus ADMIN, PETUGAS, atau MANAGER';
    END IF;

    SELECT role INTO v_role_lama FROM users WHERE id_user = p_id_target AND is_active = 1 FOR UPDATE;

    IF v_role_lama IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'User tidak ditemukan';
    END IF;

    -- mencegah sistem kehilangan ADMIN karena admin menurunkan role dirinya sendiri
    IF p_id_target = p_id_user AND p_role <> v_role_lama THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Tidak dapat mengubah role akun sendiri';
    END IF;

    UPDATE users
    SET nama = TRIM(p_nama),
        username = TRIM(p_username),
        role = p_role,
        password = IF(p_password IS NULL OR p_password = '', password, hash_password(p_password))
    WHERE id_user = p_id_target;

    COMMIT;
END$$

-- ===================== DELETE / SOFT DELETE =====================
CREATE PROCEDURE hapus_user(
    IN p_id_user INT,
    IN p_id_target INT
)
BEGIN
    DECLARE v_ada INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN yang dapat mengelola akun';
    END IF;

    IF p_id_target = p_id_user THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Tidak dapat menghapus akun sendiri';
    END IF;

    SELECT COUNT(*) INTO v_ada FROM users WHERE id_user = p_id_target AND is_active = 1 FOR UPDATE;

    IF v_ada = 0 THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'User tidak ditemukan';
    END IF;

    UPDATE users SET is_active = 0 WHERE id_user = p_id_target;

    COMMIT;
END$$

DELIMITER ;
