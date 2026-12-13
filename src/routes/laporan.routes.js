const express = require("express");
const router = express.Router();

const controller = require("../controllers/laporan.controller");
const { authenticate, authorize } = require("../middleware/auth.middleware");

// Laporan (ADMIN, MANAGER)
router.get("/stok", authenticate, authorize("ADMIN", "MANAGER"), controller.getLaporanStok);

// ?tanggal_awal=YYYY-MM-DD&tanggal_akhir=YYYY-MM-DD
router.get("/barang-masuk", authenticate, authorize("ADMIN", "MANAGER"), controller.getLaporanBarangMasuk);
router.get("/barang-keluar", authenticate, authorize("ADMIN", "MANAGER"), controller.getLaporanBarangKeluar);

module.exports = router;
