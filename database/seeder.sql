USE inventory_mbd;

INSERT INTO users (nama, username, password, role)
VALUES
    ('Administrator', 'admin',    SHA2('admin123', 256),    'ADMIN'),
    ('Petugas Gudang', 'petugas', SHA2('petugas123', 256),  'PETUGAS'),
    ('Manager Toko',  'manager',  SHA2('manager123', 256),  'MANAGER');

INSERT INTO barang (kode_barang, nama_barang, kategori, stok, stok_minimum)
VALUES
    ('BRG001', 'Beras 5 Kg',        'Sembako', 20, 5),
    ('BRG002', 'Minyak Goreng 1 L', 'Sembako', 30, 10),
    ('BRG003', 'Gula 1 Kg',         'Sembako', 15, 5),
    ('BRG004', 'Teh Celup',         'Minuman', 50, 10),
    ('BRG005', 'Kopi Bubuk',        'Minuman', 8,  10);
