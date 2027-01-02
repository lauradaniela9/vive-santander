import { Router } from "express";
import { z } from "zod";
import { query } from "../db.js";
import { autenticar, soloOrganizadores } from "../auth.js";
import { asyncHandler } from "../utils.js";

const router = Router();

const SELECT_LUGAR = `
  SELECT l.id, l.nombre, l.descripcion, l.municipio, l.tematica,
         l.lat, l.lng, l.imagen_url, l.direccion, l.fuente, l.fuente_url, l.activo, l.creado_en
  FROM lugares_turisticos l
`;

function serializar(fila) {
  return {
    id: fila.id,
    nombre: fila.nombre,
    descripcion: fila.descripcion,
    municipio: fila.municipio,
    tematica: fila.tematica,
    lat: Number(fila.lat),
    lng: Number(fila.lng),
    imagen_url: fila.imagen_url,
    direccion: fila.direccion || "",
    fuente: fila.fuente,
    fuente_url: fila.fuente_url,
    activo: fila.activo,
    creado_en: fila.creado_en,
    distancia_km: fila.distancia_km == null ? null : Number(fila.distancia_km),
  };
}

router.get(
  "/lugares",
  asyncHandler(async (req, res) => {
    const { q, tematica, municipio, lat, lng } = req.query;
    const params = [];
    const add = (valor) => {
      params.push(valor);
      return `$${params.length}`;
    };
    const condiciones = ["l.activo = true"];

    let punto = null;
    if (lat !== undefined && lng !== undefined && lat !== "" && lng !== "") {
      const latNum = Number(lat);
      const lngNum = Number(lng);
      if (Number.isFinite(latNum) && Number.isFinite(lngNum)) {
        punto = `ST_SetSRID(ST_MakePoint(${add(lngNum)}, ${add(latNum)}), 4326)::geography`;
      }
    }
    if (q) {
      const patron = `%${String(q).trim()}%`;
      const p = add(patron);
      condiciones.push(
        `(l.nombre ILIKE ${p} OR l.descripcion ILIKE ${p} OR l.municipio ILIKE ${p})`,
      );
    }
    if (tematica) {
      const lista = String(tematica).split(",").map((s) => s.trim()).filter(Boolean);
      if (lista.length) condiciones.push(`l.tematica = ANY(${add(lista)})`);
    }
    if (municipio) condiciones.push(`l.municipio = ${add(String(municipio))}`);

    const distancia = punto
      ? `, ROUND((ST_Distance(l.geog, ${punto}) / 1000)::numeric, 1) AS distancia_km`
      : ", NULL::numeric AS distancia_km";
    const orden = punto ? "distancia_km ASC NULLS LAST, l.nombre ASC" : "l.nombre ASC";
    const limite = Math.min(Math.max(Number(req.query.limite) || 200, 1), 300);

    const { rows } = await query(
      `${SELECT_LUGAR.replace("FROM lugares_turisticos l", `${distancia} FROM lugares_turisticos l`)}
       WHERE ${condiciones.join(" AND ")}
       ORDER BY ${orden}
       LIMIT ${limite}`,
      params,
    );
    res.json({ lugares: rows.map(serializar), total: rows.length });
  }),
);

router.get(
  "/lugares/:id",
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) return res.status(400).json({ error: "Lugar inválido." });
    const { rows } = await query(`${SELECT_LUGAR} WHERE l.id = $1`, [id]);
    if (!rows[0]) return res.status(404).json({ error: "El lugar no existe." });
    res.json({ lugar: serializar(rows[0]) });
  }),
);

const lugarSchema = z.object({
  nombre: z.string().trim().min(3, "El nombre debe tener al menos 3 caracteres.").max(140),
  descripcion: z
    .string()
    .trim()
    .min(20, "Describe el lugar en al menos 20 caracteres.")
    .max(2000),
  municipio: z.string().trim().min(2, "Escribe el municipio.").max(80),
  tematica: z.enum(["naturaleza", "patrimonio", "aventura", "mirador"], {
    error: "La temática debe ser naturaleza, patrimonio, aventura o mirador.",
  }),
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  imagen_url: z.string().trim().max(500).optional().nullable(),
  fuente: z.string().trim().min(3, "Indica la fuente del dato (por ejemplo, Wikipedia u OpenStreetMap).").max(160),
  fuente_url: z.string().trim().max(500).url("La URL de la fuente no es válida."),
  activo: z.boolean().optional().default(true),
});

router.get(
  "/mis-lugares",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (_req, res) => {
    const { rows } = await query(`${SELECT_LUGAR} ORDER BY l.activo DESC, l.nombre ASC`);
    res.json({ lugares: rows.map(serializar), total: rows.length });
  }),
);

router.post(
  "/lugares",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const datos = lugarSchema.parse(req.body);
    const { rows } = await query(
      `INSERT INTO lugares_turisticos
         (nombre, descripcion, municipio, tematica, lat, lng, imagen_url, fuente, fuente_url, activo)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
       RETURNING id`,
      [
        datos.nombre, datos.descripcion, datos.municipio, datos.tematica, datos.lat, datos.lng,
        datos.imagen_url || null, datos.fuente, datos.fuente_url, datos.activo,
      ],
    );
    const creado = await query(`${SELECT_LUGAR} WHERE l.id = $1`, [rows[0].id]);
    res.status(201).json({ lugar: serializar(creado.rows[0]) });
  }),
);

router.put(
  "/lugares/:id",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) return res.status(400).json({ error: "Lugar inválido." });
    const datos = lugarSchema.parse(req.body);
    const { rows } = await query(
      `UPDATE lugares_turisticos SET
         nombre=$1, descripcion=$2, municipio=$3, tematica=$4, lat=$5, lng=$6,
         imagen_url=$7, fuente=$8, fuente_url=$9, activo=$10
       WHERE id=$11 RETURNING id`,
      [
        datos.nombre, datos.descripcion, datos.municipio, datos.tematica, datos.lat, datos.lng,
        datos.imagen_url || null, datos.fuente, datos.fuente_url, datos.activo, id,
      ],
    );
    if (!rows[0]) return res.status(404).json({ error: "El lugar no existe." });
    const actualizado = await query(`${SELECT_LUGAR} WHERE l.id = $1`, [id]);
    res.json({ lugar: serializar(actualizado.rows[0]) });
  }),
);

router.delete(
  "/lugares/:id",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) return res.status(400).json({ error: "Lugar inválido." });
    const { rows } = await query("DELETE FROM lugares_turisticos WHERE id = $1 RETURNING id", [id]);
    if (!rows[0]) return res.status(404).json({ error: "El lugar no existe." });
    res.json({ ok: true });
  }),
);

export default router;
