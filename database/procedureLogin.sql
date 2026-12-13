-- USECASE 1 : LOGIN (ADMIN, PETUGAS, MANAGER)
USE inventory_mbd;

DROP PROCEDURE IF EXISTS login_user;

DELIMITER $$

CREATE PROCEDURE login_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255)
)
BEGIN
    DECLARE v_id_user INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_username IS NULL OR TRIM(p_username) = ''
       OR p_password IS NULL OR p_password = '' THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'Username dan password wajib diisi';
    END IF;

    SELECT id_user
    INTO v_id_user
    FROM users
    WHERE username = p_username
      AND password = hash_password(p_password)
      AND is_active = 1
    LIMIT 1;

    IF v_id_user IS NULL THEN
        SIGNAL SQLSTATE '45001'
        SET MESSAGE_TEXT = 'Username atau password salah';
    END IF;

    SELECT id_user, nama, username, role
    FROM users
    WHERE id_user = v_id_user;

    COMMIT;
END$$

DELIMITER ;
