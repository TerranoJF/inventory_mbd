const express = require("express");
const router = express.Router();

const controller = require("../controllers/barangMasuk.controller");
const { authenticate, authorize } = require("../middleware/auth.middleware");

// CRUD Barang masuk (ADMIN, PETUGAS)
router.post("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.create);
router.get("/", authenticate, authorize("ADMIN", "PETUGAS"), controller.getAll);
router.get("/:id_masuk", authenticate, authorize("ADMIN", "PETUGAS"), controller.getById);
router.put("/:id_masuk", authenticate, authorize("ADMIN", "PETUGAS"), controller.update);
router.delete("/:id_masuk", authenticate, authorize("ADMIN", "PETUGAS"), controller.remove);

module.exports = router;
