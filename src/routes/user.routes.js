const express = require("express");
const router = express.Router();

const controller = require("../controllers/user.controller");
const { authenticate, authorize } = require("../middleware/auth.middleware");

// CRUD Akun (ADMIN)
router.post("/", authenticate, authorize("ADMIN"), controller.create);
router.get("/", authenticate, authorize("ADMIN"), controller.getAll);
router.get("/:id_user", authenticate, authorize("ADMIN"), controller.getById);
router.put("/:id_user", authenticate, authorize("ADMIN"), controller.update);
router.delete("/:id_user", authenticate, authorize("ADMIN"), controller.remove);

module.exports = router;
