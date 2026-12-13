const callProcedure = async (db, procedureName, params = []) => {
    const placeholders = params.map(() => "?").join(", ");
    const sql = `CALL ${procedureName}(${placeholders})`;

    const values = params.map((p) => (p === undefined ? null : p));

    const [result] = await db.query(sql, values);
 
    return Array.isArray(result) ? result[0] : [];
};

// Kode SQLSTATE buatan procedure (SIGNAL) -> HTTP status
const SQLSTATE_TO_HTTP = {
    "45001": 401, // login gagal
    "45003": 403, // role tidak berhak
    "45004": 400, // input tidak valid
    "45005": 404, // data tidak ditemukan
    "45006": 409, // data duplikat
    "45007": 409, // stok tidak cukup
    "45008": 409  // data induk nonaktif (mis. barang nonaktif), aksi tidak diizinkan
};

// Error bawaan MySQL yang masih wajar dipetakan (bukan SIGNAL dari procedure)
const ERRNO_TO_HTTP = {
    1370: [403, "Anda tidak memiliki hak akses"],          // EXECUTE ditolak GRANT
    1292: [400, "Format input tidak valid"],               // tanggal/angka salah format
    1366: [400, "Format input tidak valid"],
    1265: [400, "Format input tidak valid"],
    1264: [400, "Nilai input di luar batas yang diizinkan"],
    1406: [400, "Input terlalu panjang"],
    1525: [400, "Format input tidak valid"],
    1318: [400, "Jumlah parameter tidak sesuai"]           // mis. body berisi array
};

const handleDbError = (res, err) => {
    const status = SQLSTATE_TO_HTTP[err.sqlState];

    if (status) {
        return res.status(status).json({ message: err.sqlMessage });
    }

    const mapped = ERRNO_TO_HTTP[err.errno];

    if (mapped) {
        return res.status(mapped[0]).json({ message: mapped[1] });
    }

    console.error(err);
    return res.status(500).json({ message: "Terjadi kesalahan pada server" });
};

module.exports = { callProcedure, handleDbError };
