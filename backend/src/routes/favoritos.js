import { Router } from "express";
import { query } from "../db.js";
import { autenticar } from "../auth.js";
import { asyncHandler } from "../utils.js";
import { SELECT_EVENTO, serializar } from "./eventos.js";

const router = Router();

router.get(
  "/favoritos",
  autenticar,
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `${SELECT_EVENTO}
       JOIN favoritos f ON f.evento_id = e.id
       WHERE f.usuario_id = $1 AND e.estado = 'publicado' AND e.inicio >= now()
       ORDER BY e.inicio ASC`,
      [req.usuario.id],
    );
    res.json({ favoritos: rows.map(serializar) });
  }),
);

router.post(
  "/favoritos/:eventoId",
  autenticar,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.eventoId);
    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({ error: "Evento inválido." });
    }
    const { rows } = await query("SELECT estado FROM eventos WHERE id = $1", [id]);
    if (!rows[0]) return res.status(404).json({ error: "El evento no existe." });
    if (rows[0].estado !== "publicado") {
      return res.status(409).json({ error: "Este evento no está disponible." });
    }
    await query(
      `INSERT INTO favoritos (usuario_id, evento_id) VALUES ($1, $2)
       ON CONFLICT (usuario_id, evento_id) DO NOTHING`,
      [req.usuario.id, id],
    );
    res.json({ ok: true, favorito: true });
  }),
);

router.delete(
  "/favoritos/:eventoId",
  autenticar,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.eventoId);
    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({ error: "Evento inválido." });
    }
    await query("DELETE FROM favoritos WHERE usuario_id = $1 AND evento_id = $2", [
      req.usuario.id,
      id,
    ]);
    res.json({ ok: true, favorito: false });
  }),
);

export default router;
