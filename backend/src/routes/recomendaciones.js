import { Router } from "express";
import { query } from "../db.js";
import { autenticarOpcional } from "../auth.js";
import { asyncHandler } from "../utils.js";

const router = Router();

router.get(
  "/recomendaciones",
  autenticarOpcional,
  asyncHandler(async (req, res) => {
    const { lat, lng } = req.query;
    const params = [];
    const add = (valor) => {
      params.push(valor);
      return `$${params.length}`;
    };

    let punto = null;
    const latNum = Number(lat);
    const lngNum = Number(lng);
    if (Number.isFinite(latNum) && Number.isFinite(lngNum)) {
      punto = `ST_SetSRID(ST_MakePoint(${add(lngNum)}, ${add(latNum)}), 4326)::geography`;
    }

    let intereses = req.usuario?.preferencias || [];
    if (req.query.categorias) {
      intereses = String(req.query.categorias).split(",").map((s) => s.trim()).filter(Boolean);
    }
    const pIntereses = add(intereses);

    const distancia = punto
      ? `ROUND((ST_Distance(e.geog, ${punto}) / 1000)::numeric, 1)`
      : "NULL::numeric";
    const coincide = `(c.slug = ANY(${pIntereses}::text[]))`;

    const { rows } = await query(
      `WITH base AS (
         SELECT e.id, e.titulo, e.descripcion, e.municipio, e.lugar, e.direccion,
                e.lat, e.lng, e.inicio, e.fin, e.aforo, e.precio, e.imagen_url,
                e.lat AS latitud, e.lng AS longitud,
                c.slug AS categoria_slug, c.nombre AS categoria, c.color AS categoria_color,
                COALESCE(rv.reservados, 0)::int AS reservados,
                (e.aforo - COALESCE(rv.reservados, 0))::int AS cupos_disponibles,
                (EXTRACT(EPOCH FROM (e.inicio - now())) / 86400.0) AS dias,
                ${distancia} AS distancia_km,
                ${coincide} AS coincide
         FROM eventos e
         JOIN categorias c ON c.id = e.categoria_id
         LEFT JOIN LATERAL (
           SELECT COALESCE(SUM(r.cantidad), 0)::int AS reservados
           FROM reservas r
           WHERE r.evento_id = e.id AND r.estado = 'confirmada'
         ) rv ON true
         WHERE e.estado = 'publicado' AND e.inicio > now()
           AND e.aforo > COALESCE(rv.reservados, 0)
       )
       SELECT *,
              LEAST(100, ROUND((
                CASE WHEN coincide THEN 45 ELSE 0 END
                + CASE WHEN distancia_km IS NOT NULL
                       THEN GREATEST(0, 35 - distancia_km * 1.2) ELSE 0 END
                + CASE WHEN dias <= 7 THEN 25 WHEN dias <= 30 THEN 12 ELSE 4 END
              )::numeric, 1)) AS score
       FROM base
       ORDER BY score DESC, inicio ASC
       LIMIT 12`,
      params,
    );

    const recomendaciones = rows.map((f) => {
      const motivos = [];
      if (f.coincide) motivos.push("Coincide con tus intereses");
      if (f.distancia_km != null && Number(f.distancia_km) <= 20) {
        motivos.push(`A ${Number(f.distancia_km)} km de ti`);
      }
      if (Number(f.dias) <= 7) motivos.push("Muy pronto");
      if (motivos.length === 0) motivos.push("Una opción para descubrir Santander");

      return {
        id: f.id,
        titulo: f.titulo,
        descripcion: f.descripcion,
        municipio: f.municipio,
        lugar: f.lugar,
        direccion: f.direccion,
        lat: Number(f.lat),
        lng: Number(f.lng),
        inicio: f.inicio,
        fin: f.fin,
        aforo: f.aforo,
        precio: Number(f.precio),
        imagen_url: f.imagen_url,
        categoria: f.categoria_slug,
        categoria_nombre: f.categoria,
        categoria_color: f.categoria_color,
        reservados: f.reservados,
        cupos_disponibles: f.cupos_disponibles,
        distancia_km: f.distancia_km == null ? null : Number(f.distancia_km),
        score: Number(f.score),
        motivos,
        conIntereses: Boolean(f.coincide),
      };
    });

    res.json({
      recomendaciones,
      personalizado: intereses.length > 0 || punto !== null,
      intereses,
      ubicacion: punto ? { lat: latNum, lng: lngNum } : null,
    });
  }),
);

export default router;
