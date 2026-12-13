const { callProcedure, handleDbError } = require("../utils/db");

// CRUD USERS / AKUN
// Backend hanya CALL procedure. Hak akses: ADMIN

// CREATE  ->  CALL tambah_user
exports.create = async (req, res) => {
    const { nama, username, password, role } = req.body ?? {};

    try {
        const rows = await callProcedure(req.db, "tambah_user", [
            req.user.id_user,
            nama,
            username,
            password,
            role
        ]);

        res.status(201).json({
            message: "Akun berhasil ditambahkan",
            data: { id_user: rows[0].id_user }
        });
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ (daftar)  ->  CALL lihat_users(id_user, limit, offset)
exports.getAll = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "lihat_users", [
            req.user.id_user,
            req.query.limit,
            req.query.offset
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// READ  ->  CALL detail_user(id_user, id_user)
exports.getById = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "detail_user", [
            req.user.id_user,
            req.params.id_user
        ]);

        res.json(rows[0]);
    } catch (err) {
        handleDbError(res, err);
    }
};

// UPDATE  ->  CALL ubah_user
exports.update = async (req, res) => {
    const { nama, username, password, role } = req.body ?? {};

    try {
        await callProcedure(req.db, "ubah_user", [
            req.user.id_user,
            req.params.id_user,
            nama,
            username,
            password,
            role
        ]);

        res.json({ message: "Akun berhasil diubah" });
    } catch (err) {
        handleDbError(res, err);
    }
};

// DELETE  ->  CALL hapus_user(id_user, id_user)
exports.remove = async (req, res) => {
    try {
        await callProcedure(req.db, "hapus_user", [
            req.user.id_user,
            req.params.id_user
        ]);

        res.json({ message: "Akun berhasil dihapus" });
    } catch (err) {
        handleDbError(res, err);
    }
};
