const jwt = require("jsonwebtoken");
const { getDatabaseByRole } = require("../config/databaseRoles");
const { callProcedure, handleDbError } = require("../utils/db");

// USECASE: LOGIN  ->  CALL login_user(username, password)
exports.login = async (req, res) => {
    const { username, password } = req.body ?? {};

    try {
        const rows = await callProcedure(
            getDatabaseByRole("LOGIN"),
            "login_user", [username, password]
        );

        const user = rows[0];

        const token = jwt.sign(
            { id_user: user.id_user, role: user.role },
            process.env.JWT_SECRET,
            { expiresIn: "1000h" }
        );

        res.json({ message: "Login berhasil", token, user });
    } catch (err) {
        handleDbError(res, err);
    }
};
