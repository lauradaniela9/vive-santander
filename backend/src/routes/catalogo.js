import { Router } from "express";
import { query } from "../db.js";
import { asyncHandler } from "../utils.js";

const router = Router();

router.get(
  "/categorias",
  asyncHandler(async (_req, res) => {
    const { rows } = await query(
      `SELECT c.id, c.slug, c.nombre, c.color,
              (SELECT count(*) FROM eventos e
               WHERE e.categoria_id = c.id AND e.estado = 'publicado' AND e.inicio > now())::int AS eventos
       FROM categorias c
       ORDER BY c.nombre`,
    );
    res.json({ categorias: rows });
  }),
);

router.get(
  "/municipios",
  asyncHandler(async (_req, res) => {
    const { rows } = await query(
      `SELECT municipio, count(*)::int AS eventos
       FROM eventos
       WHERE estado = 'publicado' AND inicio > now()
       GROUP BY municipio
       ORDER BY municipio`,
    );
    res.json({ municipios: rows });
  }),
);

export default router;
