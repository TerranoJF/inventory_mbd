USE inventory_mbd;

DROP VIEW IF EXISTS view_users;
DROP VIEW IF EXISTS view_barang;
DROP VIEW IF EXISTS view_barang_masuk;
DROP VIEW IF EXISTS view_barang_keluar;
DROP VIEW IF EXISTS view_laporan_stok;

-- password sengaja TIDAK ikut ditampilkan
CREATE VIEW view_users AS
SELECT
    id_user,
    nama,
    username,
    role,
    created_at
FROM users
WHERE is_active = 1;

CREATE VIEW view_barang AS
SELECT
    kode_barang,
    nama_barang,
    kategori,
    stok,
    stok_minimum,
    CASE
        WHEN stok <= stok_minimum THEN 'PERLU RESTOCK'
        ELSE 'AMAN'
    END AS status_stok,
    created_at,
    updated_at
FROM barang
WHERE is_active = 1;

CREATE VIEW view_barang_masuk AS
SELECT
    m.id_masuk,
    m.kode_barang,
    b.nama_barang,
    m.id_user,
    u.nama AS nama_user,
    m.jumlah,
    m.harga_masuk,
    (m.jumlah * m.harga_masuk) AS total_harga,
    m.tanggal_masuk,
    m.created_at,
    m.updated_at
FROM barang_masuk m
JOIN barang b ON b.kode_barang = m.kode_barang
JOIN users u ON u.id_user = m.id_user
WHERE m.is_active = 1;

CREATE VIEW view_barang_keluar AS
SELECT
    k.id_keluar,
    k.kode_barang,
    b.nama_barang,
    k.id_user,
    u.nama AS nama_user,
    k.jumlah,
    k.harga_keluar,
    (k.jumlah * k.harga_keluar) AS total_harga,
    k.tanggal_keluar,
    k.created_at,
    k.updated_at
FROM barang_keluar k
JOIN barang b ON b.kode_barang = k.kode_barang
JOIN users u ON u.id_user = k.id_user
WHERE k.is_active = 1;

CREATE VIEW view_laporan_stok AS
SELECT
    kode_barang,
    nama_barang,
    kategori,
    stok,
    stok_minimum,
    CASE
        WHEN stok <= stok_minimum THEN 'PERLU RESTOCK'
        ELSE 'AMAN'
    END AS status_stok
FROM barang
WHERE is_active = 1;
