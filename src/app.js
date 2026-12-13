require("dotenv").config();
const express = require("express");

const authRoutes = require("./routes/auth.routes");
const userRoutes = require("./routes/user.routes");
const barangRoutes = require("./routes/barang.routes");
const barangMasukRoutes = require("./routes/barangMasuk.routes");
const barangKeluarRoutes = require("./routes/barangKeluar.routes");
const laporanRoutes = require("./routes/laporan.routes");

const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

app.get("/", (req, res) => {
    res.json({ message: "API inventory_mbd MBD berjalan" });
});

app.use("/api/auth", authRoutes);                  // Login
app.use("/api/users", userRoutes);                 // CRUD akun (ADMIN)
app.use("/api/barang", barangRoutes);              // CRUD barang (ADMIN, PETUGAS)
app.use("/api/barang-masuk", barangMasukRoutes);   // CRUD barang masuk (ADMIN, PETUGAS)
app.use("/api/barang-keluar", barangKeluarRoutes); // CRUD barang keluar (ADMIN, PETUGAS)
app.use("/api/laporan", laporanRoutes);            // Laporan stok, barang masuk & keluar (ADMIN, MANAGER)

app.listen(PORT, () => {
    console.log(`Server berjalan di http://localhost:${PORT}`);
});
