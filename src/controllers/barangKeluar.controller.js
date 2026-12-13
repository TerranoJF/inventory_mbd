const { callProcedure, handleDbError } = require("../utils/db");

// CRUD BARANG KELUAR
// Backend hanya CALL procedure. Hak akses: ADMIN, PETUGAS

// CREATE  ->  CALL tambah_barang_keluar
exports.create = async (req, res) => {
    const { kode_barang, jumlah, harga_keluar } = req.body ?? {};

    try {
        const rows = await callProcedure(req.db, "tambah_barang_keluar", [
            req.user.id_user,
            kode_barang,
            jumlah,
            harga_keluar
        ]);

        res.status(201).json({
            message: "Barang keluar berhasil ditambahkan",
            data: rows[0]
        });
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ (daftar)  ->  CALL lihat_barang_keluar(id_user, limit, offset)
exports.getAll = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "lihat_barang_keluar", [
            req.user.id_user,
            req.query.limit,
            req.query.offset
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ  ->  CALL detail_barang_keluar(id_user, id_keluar)
exports.getById = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "detail_barang_keluar", [
            req.user.id_user,
            req.params.id_keluar
        ]);

        res.json(rows[0]);
    } catch (err) {
        handleDbError(res, err);
    }
};

// UPDATE  ->  CALL ubah_barang_keluar
exports.update = async (req, res) => {
    const { jumlah, harga_keluar } = req.body ?? {};

    try {
        const rows = await callProcedure(req.db, "ubah_barang_keluar", [
            req.user.id_user,
            req.params.id_keluar,
            jumlah,
            harga_keluar
        ]);

        res.json({ message: "Barang keluar berhasil diubah", data: rows[0] });
    } catch (err) {
        handleDbError(res, err);
    }
};

// DELETE  ->  CALL hapus_barang_keluar(id_user, id_keluar)
exports.remove = async (req, res) => {
    try {
        await callProcedure(req.db, "hapus_barang_keluar", [
            req.user.id_user,
            req.params.id_keluar
        ]);

        res.json({ message: "Barang keluar berhasil dihapus" });
    } catch (err) {
        handleDbError(res, err);
    }
};
