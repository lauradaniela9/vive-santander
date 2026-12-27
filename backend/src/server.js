import "dotenv/config";
import express from "express";
import cors from "cors";
import { query } from "./db.js";
import authRoutes from "./routes/auth.js";
import eventosRoutes from "./routes/eventos.js";
import reservasRoutes from "./routes/reservas.js";
import recomendacionesRoutes from "./routes/recomendaciones.js";
import catalogoRoutes from "./routes/catalogo.js";
import favoritosRoutes from "./routes/favoritos.js";
import lugaresRoutes from "./routes/lugares.js";

const app = express();

const origenesPermitidos = new Set(
  (process.env.CORS_ORIGINS || "")
    .split(",")
    .map((origen) => origen.trim())
    .filter(Boolean),
);
const esOrigenLocal = (origen) => /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origen);

app.set("trust proxy", 1);
app.use(
  cors({
    origin(origen, callback) {
      if (!origen || origenesPermitidos.has(origen) || esOrigenLocal(origen)) {
        return callback(null, true);
      }
      const error = new Error("Origen no permitido por CORS.");
      error.status = 403;
      return callback(error);
    },
  }),
);
app.use(express.json({ limit: "1mb" }));

app.get("/api/salud", async (_req, res) => {
  try {
    const { rows } = await query("SELECT now() AS ahora");
    res.json({ ok: true, base: "conectada", ahora: rows[0].ahora });
  } catch (error) {
    console.error("Error de base en /api/salud:", error?.message || error);
    res.status(503).json({ ok: false, base: "sin conexión" });
  }
});

app.use("/api/auth", authRoutes);
app.use("/api", eventosRoutes);
app.use("/api", reservasRoutes);
app.use("/api", recomendacionesRoutes);
app.use("/api", catalogoRoutes);
app.use("/api", favoritosRoutes);
app.use("/api", lugaresRoutes);

app.use("/api", (_req, res) => {
  res.status(404).json({ error: "Ruta no encontrada." });
});

app.use((err, _req, res, _next) => {
  if (err?.issues?.length) {
    return res.status(400).json({ error: err.issues[0].message });
  }
  if (err?.code === "23505") {
    return res.status(409).json({ error: "Ese registro ya existe." });
  }
  const estado = err.status || 500;
  if (estado >= 500) console.error(err);
  res.status(estado).json({
    error: estado >= 500 ? "Ocurrió un error en el servidor." : err.message,
  });
});

const PORT = Number(process.env.PORT) || 4000;
app.listen(PORT, () => {
  console.log(`API Vive Santander en http://localhost:${PORT}/api/salud`);
});
