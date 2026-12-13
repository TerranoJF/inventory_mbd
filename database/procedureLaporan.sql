-- LAPORAN (ADMIN, MANAGER) - hanya membaca view lewat procedure
-- laporan_stok          : stok semua barang
-- laporan_barang_masuk  : barang masuk berdasarkan rentang tanggal
-- laporan_barang_keluar : barang keluar berdasarkan rentang tanggal

USE inventory_mbd;

DROP PROCEDURE IF EXISTS laporan_stok;
DROP PROCEDURE IF EXISTS laporan_barang_masuk;
DROP PROCEDURE IF EXISTS laporan_barang_keluar;

DELIMITER $$

CREATE PROCEDURE laporan_stok(
    IN p_id_user INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,MANAGER') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan MANAGER yang dapat melihat laporan';
    END IF;

    SELECT kode_barang, nama_barang, kategori, stok, stok_minimum, status_stok
    FROM view_laporan_stok
    ORDER BY nama_barang;

    COMMIT;
END$$

CREATE PROCEDURE laporan_barang_masuk(
    IN p_id_user INT,
    IN p_tanggal_awal DATE,
    IN p_tanggal_akhir DATE
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,MANAGER') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan MANAGER yang dapat melihat laporan';
    END IF;

    IF p_tanggal_awal IS NULL OR p_tanggal_akhir IS NULL THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal dan tanggal_akhir wajib diisi (format YYYY-MM-DD)';
    END IF;

    IF p_tanggal_awal > p_tanggal_akhir THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal tidak boleh lebih besar dari tanggal_akhir';
    END IF;

    -- batas atas memakai "< tanggal_akhir + 1 hari" agar index tanggal_masuk tetap terpakai
    SELECT id_masuk, kode_barang, nama_barang, nama_user, jumlah, harga_masuk, total_harga, tanggal_masuk
    FROM view_barang_masuk
    WHERE tanggal_masuk >= p_tanggal_awal
      AND tanggal_masuk <  DATE_ADD(p_tanggal_akhir, INTERVAL 1 DAY)
    ORDER BY tanggal_masuk, id_masuk;

    COMMIT;
END$$

CREATE PROCEDURE laporan_barang_keluar(
    IN p_id_user INT,
    IN p_tanggal_awal DATE,
    IN p_tanggal_akhir DATE
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF check_role(p_id_user, 'ADMIN,MANAGER') = FALSE THEN
        SIGNAL SQLSTATE '45003'
        SET MESSAGE_TEXT = 'Akses ditolak. Hanya ADMIN dan MANAGER yang dapat melihat laporan';
    END IF;

    IF p_tanggal_awal IS NULL OR p_tanggal_akhir IS NULL THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal dan tanggal_akhir wajib diisi (format YYYY-MM-DD)';
    END IF;

    IF p_tanggal_awal > p_tanggal_akhir THEN
        SIGNAL SQLSTATE '45004'
        SET MESSAGE_TEXT = 'tanggal_awal tidak boleh lebih besar dari tanggal_akhir';
    END IF;

    SELECT id_keluar, kode_barang, nama_barang, nama_user, jumlah, harga_keluar, total_harga, tanggal_keluar
    FROM view_barang_keluar
    WHERE tanggal_keluar >= p_tanggal_awal
      AND tanggal_keluar <  DATE_ADD(p_tanggal_akhir, INTERVAL 1 DAY)
    ORDER BY tanggal_keluar, id_keluar;

    COMMIT;
END$$

DELIMITER ;
