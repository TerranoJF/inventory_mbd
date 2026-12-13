const express = require("express");
const router = express.Router();

const controller = require("../controllers/barangKeluar.controller");
const { authenticate, authorize } = require("../middleware/auth.middleware");

// CRUD Barang keluar (ADMIN, PETUGAS)
router.post("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.create);
router.get("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.getAll);
router.get("/:id_keluar", authenticate, authorize("ADMIN", "PETUGAS"), controller.getById);
router.put("/:id_keluar", authenticate, authorize("ADMIN", "PETUGAS"), controller.update);
router.delete("/:id_keluar", authenticate, authorize("ADMIN", "PETUGAS"), controller.remove);

module.exports = router;
