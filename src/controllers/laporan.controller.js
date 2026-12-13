const { callProcedure, handleDbError } = require("../utils/db");

// LAPORAN (ADMIN, MANAGER) - backend hanya CALL procedure

// CALL laporan_stok(id_user)
exports.getLaporanStok = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "laporan_stok", [req.user.id_user]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// CALL laporan_barang_masuk(id_user, tanggal_awal, tanggal_akhir)
exports.getLaporanBarangMasuk = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "laporan_barang_masuk", [
            req.user.id_user,
            req.query.tanggal_awal,
            req.query.tanggal_akhir
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};

// CALL laporan_barang_keluar(id_user, tanggal_awal, tanggal_akhir)
exports.getLaporanBarangKeluar = async (req, res) => {
    try {
        const rows = await callProcedure(req.db, "laporan_barang_keluar", [
            req.user.id_user,
            req.query.tanggal_awal,
            req.query.tanggal_akhir
        ]);

        res.json(rows);
    } catch (err) {
        handleDbError(res, err);
    }
};
