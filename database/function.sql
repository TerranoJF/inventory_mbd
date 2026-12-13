USE inventory_mbd;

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

DELIMITER ;
