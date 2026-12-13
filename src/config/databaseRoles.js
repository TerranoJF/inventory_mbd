const mysql = require("mysql2");
require("dotenv").config();

// Satu pool per role. Setiap user DB hanya punya hak EXECUTE pada procedure
// yang memang boleh dipakai role tersebut (lihat database/userPrevilage.sql).
const createPool = (user, password) => {
    return mysql
        .createPool({
            host: process.env.DB_HOST,
            port: process.env.DB_PORT,
            user,
            password,
            database: process.env.DB_NAME,
            waitForConnections: true,
            connectionLimit: 10,
            queueLimit: 0
        })
        .promise();
};

const databases = { 
    LOGIN: createPool(process.env.DB_LOGIN_USER, process.env.DB_LOGIN_PASSWORD),
    ADMIN: createPool(process.env.DB_ADMIN_USER, process.env.DB_ADMIN_PASSWORD),
    PETUGAS: createPool(process.env.DB_PETUGAS_USER, process.env.DB_PETUGAS_PASSWORD),
    MANAGER: createPool(process.env.DB_MANAGER_USER, process.env.DB_MANAGER_PASSWORD)
};

const getDatabaseByRole = (role) => {
    const db = databases[role];

    if (!db) {
        throw new Error(`Role database tidak tersedia: ${role}`);
    }

    return db;
};

module.exports = { getDatabaseByRole };
