USE inventory_mbd;

DROP FUNCTION IF EXISTS assert_role;
DROP FUNCTION IF EXISTS assert_required_text;
DROP FUNCTION IF EXISTS assert_positive;
DROP FUNCTION IF EXISTS assert_nonnegative;
DROP FUNCTION IF EXISTS assert_app_role;
DROP FUNCTION IF EXISTS assert_date_range;
DROP FUNCTION IF EXISTS assert_active_barang;
DROP FUNCTION IF EXISTS assert_barang_status;
DROP FUNCTION IF EXISTS assert_stock_available;
DROP FUNCTION IF EXISTS check_role;
DROP FUNCTION IF EXISTS hash_password;

DELIMITER $$

-- Cek apakah user punya salah satu role yang diizinkan
-- contoh: check_role(1, 'ADMIN,PETUGAS')
CREATE FUNCTION check_role(
    p_id_user INT,
    p_allowed_roles VARCHAR(100)
)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    DECLARE v_role VARCHAR(20) DEFAULT NULL;

    SELECT role
    INTO v_role
    FROM users
    WHERE id_user = p_id_user
      AND is_active = 1;

    IF v_role IS NULL THEN
        RETURN FALSE;
    END IF;

    RETURN FIND_IN_SET(v_role, p_allowed_roles) > 0;
END$$

CREATE FUNCTION hash_password(
    p_password VARCHAR(255)
)
RETURNS VARCHAR(64)
DETERMINISTIC
NO SQL
BEGIN
    RETURN SHA2(p_password, 256);
END$$

CREATE FUNCTION assert_role(
    p_id_user INT,
    p_allowed_roles VARCHAR(100),
    p_error_message VARCHAR(255)
)
RETURNS TINYINT
READS SQL DATA
BEGIN
    IF check_role(p_id_user, p_allowed_roles) = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = p_error_message;
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_required_text(
    p_value TEXT,
    p_error_message VARCHAR(255)
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_value IS NULL OR TRIM(p_value) = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = p_error_message;
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_positive(
    p_value DECIMAL(20,2),
    p_error_message VARCHAR(255)
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_value IS NULL OR p_value <= 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = p_error_message;
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_nonnegative(
    p_value DECIMAL(20,2),
    p_error_message VARCHAR(255)
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_value IS NULL OR p_value < 0 THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = p_error_message;
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_app_role(
    p_role VARCHAR(20)
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_role IS NULL OR p_role NOT IN ('ADMIN', 'PETUGAS', 'MANAGER') THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Role harus ADMIN, PETUGAS, atau MANAGER';
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_date_range(
    p_tanggal_awal DATE,
    p_tanggal_akhir DATE
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_tanggal_awal IS NULL OR p_tanggal_akhir IS NULL THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal dan tanggal_akhir wajib diisi (format YYYY-MM-DD)';
    END IF;

    IF p_tanggal_awal > p_tanggal_akhir THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal tidak boleh lebih besar dari tanggal_akhir';
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_barang_status(
    p_aktif TINYINT,
    p_not_found_message VARCHAR(255),
    p_inactive_message VARCHAR(255)
)
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    IF p_aktif IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = p_not_found_message;
    END IF;

    IF p_aktif = 0 THEN
        SIGNAL SQLSTATE '45008'
        SET MESSAGE_TEXT = p_inactive_message;
    END IF;

    RETURN 1;
END$$

CREATE FUNCTION assert_active_barang(
    p_kode_barang VARCHAR(20),
    p_not_found_message VARCHAR(255),
    p_inactive_message VARCHAR(255)
)
RETURNS TINYINT
READS SQL DATA
BEGIN
    DECLARE v_aktif TINYINT DEFAULT NULL;

    SELECT is_active
    INTO v_aktif
    FROM barang
    WHERE kode_barang = p_kode_barang;

    RETURN assert_barang_status(v_aktif, p_not_found_message, p_inactive_message);
END$$

CREATE FUNCTION assert_stock_available(
    p_kode_barang VARCHAR(20),
    p_jumlah INT,
    p_error_message VARCHAR(255)
)
RETURNS TINYINT
READS SQL DATA
BEGIN
    DECLARE v_stok INT DEFAULT NULL;

    SELECT stok
    INTO v_stok
    FROM barang
    WHERE kode_barang = p_kode_barang;

    IF v_stok IS NULL THEN
        SIGNAL SQLSTATE '45005'
        SET MESSAGE_TEXT = 'Barang tidak ditemukan';
    END IF;

    IF v_stok < p_jumlah THEN
        SIGNAL SQLSTATE '45007'
        SET MESSAGE_TEXT = p_error_message;
    END IF;

    RETURN 1;
END$$

DELIMITER ;
