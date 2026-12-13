const { callProcedure, handleDbError } = require("../utils/db");

// CRUD BARANG MASUK
// Backend hanya CALL procedure. Hak akses: ADMIN, PETUGAS

// CREATE  ->  CALL tambah_barang_masuk
exports.create = async (req, res) => {
    const { kode_barang, jumlah, harga_masuk } = req.body ?? {};

    try {
        const rows = await callProcedure(req.db, "tambah_barang_masuk", [
            req.user.id_user,
            kode_barang,
            jumlah,
            harga_masuk
        ]);

        res.status(201).json({
            message: "Barang masuk berhasil ditambahkan",
            data: rows[0]
        });
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ (daftar)  ->  CALL lihat_barang_masuk(id_user, limit, offset)
exports.getAll = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "lihat_barang_masuk", [
            req.user.id_user,
            req.query.limit,
            req.query.offset
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ  ->  CALL detail_barang_masuk(id_user, id_masuk)
exports.getById = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "detail_barang_masuk", [
            req.user.id_user,
            req.params.id_masuk
        ]);

        res.json(rows[0]);
    } catch (err) {
        handleDbError(res, err);
    }
};

// UPDATE  ->  CALL ubah_barang_masuk
exports.update = async (req, res) => {
    const { jumlah, harga_masuk } = req.body ?? {};

    try {
        const rows = await callProcedure(req.db, "ubah_barang_masuk", [
            req.user.id_user,
            req.params.id_masuk,
            jumlah,
            harga_masuk
        ]);

        res.json({ message: "Barang masuk berhasil diubah", data: rows[0] });
    } catch (err) {
        handleDbError(res, err);
    }
};

// DELETE  ->  CALL hapus_barang_masuk(id_user, id_masuk)
exports.remove = async (req, res) => {
    try {
        await callProcedure(req.db, "hapus_barang_masuk", [
            req.user.id_user,
            req.params.id_masuk
        ]);

        res.json({ message: "Barang masuk berhasil dihapus" });
    } catch (err) {
        handleDbError(res, err);
    }
};
