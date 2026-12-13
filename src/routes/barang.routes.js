const express = require("express");
const router = express.Router();

const controller = require("../controllers/barang.controller");
const { authenticate, authorize } = require("../middleware/auth.middleware");

// CRUD Barang (ADMIN, PETUGAS)
router.post("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.create);
router.get("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.getAll);
router.get("/:kode_barang", authenticate, authorize("ADMIN", "PETUGAS"), controller.getById);
router.put("/:kode_barang", authenticate, authorize("ADMIN", "PETUGAS"), controller.update);
router.delete("/:kode_barang", authenticate, authorize("ADMIN", "PETUGAS"), controller.remove);

module.exports = router;
