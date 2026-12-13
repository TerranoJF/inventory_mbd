const express = require("express");
const router = express.Router();

const authController = require("../controllers/auth.controller");

// Usecase 1 : Login (semua role)
router.post("/login", authController.login);

module.exports = router;
