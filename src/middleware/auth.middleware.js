const jwt = require("jsonwebtoken");
const { getDatabaseByRole } = require("../config/databaseRoles");

const authenticate = (req, res, next) => {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith("Bearer ")) {
        return res.status(401).json({
            message: "Token tidak ditemukan"
        });
    }

    const token = authHeader.split(" ")[1];

    try {
        const decoded = jwt.verify(
            token,
            process.env.JWT_SECRET
        );

        req.user = decoded;

        // Pilih koneksi MySQL berdasarkan role
        req.db = getDatabaseByRole(decoded.role);

        next();

    } catch (error) {
        return res.status(401).json({
            message: "Token tidak valid atau database role tidak tersedia",
            error: error.message
        });
    }
};

const authorize = (...roles) => {
    return (req, res, next) => {

        if (!roles.includes(req.user.role)) {
            return res.status(403).json({
                message: "Anda tidak memiliki hak akses"
            });
        }

        next();
    };
};

module.exports = {
    authenticate,
    authorize
};