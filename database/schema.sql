DROP DATABASE IF EXISTS inventory_mbd;
CREATE DATABASE IF NOT EXISTS inventory_mbd;

USE inventory_mbd;

CREATE TABLE IF NOT EXISTS users (
    id_user INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('ADMIN', 'PETUGAS', 'MANAGER') NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_users_username UNIQUE (username)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS barang (
    kode_barang VARCHAR(20) PRIMARY KEY,
    nama_barang VARCHAR(100) NOT NULL,
    kategori VARCHAR(50) NOT NULL,
    stok INT NOT NULL DEFAULT 0,
    stok_minimum INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_barang_aktif_kode (is_active, kode_barang)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS barang_masuk (
    id_masuk BIGINT AUTO_INCREMENT PRIMARY KEY,
    kode_barang VARCHAR(20) NOT NULL,
    id_user INT NOT NULL,
    jumlah INT NOT NULL,
    harga_masuk DECIMAL(15, 2) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    tanggal_masuk DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_barang_masuk_kode (kode_barang),
    INDEX idx_barang_masuk_user (id_user),
    INDEX idx_barang_masuk_tanggal (tanggal_masuk),
    CONSTRAINT fk_barang_masuk_barang FOREIGN KEY (kode_barang) REFERENCES barang(kode_barang),
    CONSTRAINT fk_barang_masuk_user FOREIGN KEY (id_user) REFERENCES users(id_user)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS barang_keluar (
    id_keluar BIGINT AUTO_INCREMENT PRIMARY KEY,
    kode_barang VARCHAR(20) NOT NULL,
    id_user INT NOT NULL,
    jumlah INT NOT NULL,
    harga_keluar DECIMAL(15, 2) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    tanggal_keluar DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_barang_keluar_kode (kode_barang),
    INDEX idx_barang_keluar_user (id_user),
    INDEX idx_barang_keluar_tanggal (tanggal_keluar),
    CONSTRAINT fk_barang_keluar_barang FOREIGN KEY (kode_barang) REFERENCES barang(kode_barang),
    CONSTRAINT fk_barang_keluar_user FOREIGN KEY (id_user) REFERENCES users(id_user)
) ENGINE=InnoDB;
