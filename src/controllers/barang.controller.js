const { callProcedure, handleDbError } = require("../utils/db");

// CRUD BARANG
// Backend hanya CALL procedure. Hak akses: ADMIN, PETUGAS

// CREATE  ->  CALL tambah_barang
exports.create = async (req, res) => {
    const { kode_barang, nama_barang, kategori, stok_minimum } = req.body ?? {};

    try {
        await callProcedure(req.db, "tambah_barang", [
            req.user.id_user,
            kode_barang,
            nama_barang,
            kategori,
            stok_minimum
        ]);

        res.status(201).json({
            message: "Barang berhasil ditambahkan",
            data: { kode_barang }
        });
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ (daftar)  ->  CALL lihat_barang(id_user, limit, offset)
exports.getAll = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "lihat_barang", [
            req.user.id_user,
            req.query.limit,
            req.query.offset
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ  ->  CALL detail_barang(id_user, kode_barang)
exports.getById = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "detail_barang", [
            req.user.id_user,
            req.params.kode_barang
        ]);

        res.json(rows[0]);
    } catch (err) {
        handleDbError(res, err);
    }
};

// UPDATE  ->  CALL ubah_barang
exports.update = async (req, res) => {
    const { nama_barang, kategori, stok_minimum } = req.body ?? {};

    try {
        await callProcedure(req.db, "ubah_barang", [
            req.user.id_user,
            req.params.kode_barang,
            nama_barang,
            kategori,
            stok_minimum
        ]);

        res.json({ message: "Barang berhasil diubah" });
    } catch (err) {
        handleDbError(res, err);
    }
};

// DELETE  ->  CALL hapus_barang(id_user, kode_barang)
exports.remove = async (req, res) => {
    try {
        await callProcedure(req.db, "hapus_barang", [
            req.user.id_user,
            req.params.kode_barang
        ]);

        res.json({ message: "Barang berhasil dihapus" });
    } catch (err) {
        handleDbError(res, err);
    }
};
