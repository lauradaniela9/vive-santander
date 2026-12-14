import "dotenv/config";
import express from "express";
import cors from "cors";
import { query } from "./db.js";
import authRoutes from "./routes/auth.js";
import eventosRoutes from "./routes/eventos.js";
import reservasRoutes from "./routes/reservas.js";
import recomendacionesRoutes from "./routes/recomendaciones.js";
import catalogoRoutes from "./routes/catalogo.js";

const app = express();
app.use(cors());
app.use(express.json({ limit: "1mb" }));

app.get("/api/salud", async (_req, res) => {
  try {
    const { rows } = await query("SELECT now() AS ahora");
    res.json({ ok: true, base: "conectada", ahora: rows[0].ahora });
  } catch {
    res.status(503).json({ ok: false, base: "sin conexión" });
  }
});

app.use("/api/auth", authRoutes);
app.use("/api", eventosRoutes);
app.use("/api", reservasRoutes);
app.use("/api", recomendacionesRoutes);
app.use("/api", catalogoRoutes);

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
