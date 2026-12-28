import { Router } from "express";
import { z } from "zod";
import { query } from "../db.js";
import { autenticar, soloOrganizadores } from "../auth.js";
import { asyncHandler } from "../utils.js";

const router = Router();

export const SELECT_EVENTO = `
  SELECT e.id, e.titulo, e.descripcion, e.municipio, e.lugar, e.direccion,
         e.lat, e.lng, e.inicio, e.fin, e.aforo, e.precio, e.imagen_url, e.estado,
         e.organizador_id,
         c.slug AS categoria_slug, c.nombre AS categoria, c.color AS categoria_color,
         COALESCE(rv.reservados, 0)::int AS reservados,
         (e.aforo - COALESCE(rv.reservados, 0))::int AS cupos_disponibles
  FROM eventos e
  JOIN categorias c ON c.id = e.categoria_id
  LEFT JOIN LATERAL (
    SELECT COALESCE(SUM(r.cantidad), 0)::int AS reservados
    FROM reservas r
    WHERE r.evento_id = e.id AND r.estado = 'confirmada'
  ) rv ON true
`;

export function serializar(fila) {
  return {
    id: fila.id,
    titulo: fila.titulo,
    descripcion: fila.descripcion,
    municipio: fila.municipio,
    lugar: fila.lugar,
    direccion: fila.direccion,
    lat: Number(fila.lat),
    lng: Number(fila.lng),
    inicio: fila.inicio,
    fin: fila.fin,
    aforo: fila.aforo,
    precio: Number(fila.precio),
    imagen_url: fila.imagen_url,
    estado: fila.estado,
    organizador_id: fila.organizador_id,
    categoria: fila.categoria_slug,
    categoria_nombre: fila.categoria,
    categoria_color: fila.categoria_color,
    reservados: fila.reservados,
    cupos_disponibles: fila.cupos_disponibles,
    distancia_km: fila.distancia_km == null ? null : Number(fila.distancia_km),
    organizador: fila.organizador_nombre ? { nombre: fila.organizador_nombre } : undefined,
  };
}

router.get(
  "/eventos",
  asyncHandler(async (req, res) => {
    const { q, categoria, municipio, desde, hasta, lat, lng, radio, orden } = req.query;
    const params = [];
    const add = (valor) => {
      params.push(valor);
      return `$${params.length}`;
    };

    const condiciones = ["e.estado = 'publicado'", "e.inicio >= now()"];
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
        `(e.titulo ILIKE ${p} OR e.descripcion ILIKE ${p} OR e.lugar ILIKE ${p} OR e.municipio ILIKE ${p})`,
      );
    }
    if (categoria) {
      const lista = String(categoria).split(",").map((s) => s.trim()).filter(Boolean);
      if (lista.length) condiciones.push(`c.slug = ANY(${add(lista)})`);
    }
    if (municipio) condiciones.push(`e.municipio = ${add(String(municipio))}`);
    if (desde) condiciones.push(`e.inicio >= ${add(String(desde))}`);
    if (hasta) condiciones.push(`e.inicio < (${add(String(hasta))}::date + interval '1 day')`);
    if (punto && radio) {
      const metros = Math.max(1, Number(radio)) * 1000;
      condiciones.push(`ST_DWithin(e.geog, ${punto}, ${add(metros)})`);
    }

    const distancia = punto
      ? `ROUND((ST_Distance(e.geog, ${punto}) / 1000)::numeric, 1) AS distancia_km`
      : "NULL::numeric AS distancia_km";

    const ordenes = {
      fecha: "e.inicio ASC",
      precio: "e.precio ASC, e.inicio ASC",
      distancia: "distancia_km ASC NULLS LAST, e.inicio ASC",
    };
    const ordenSql = ordenes[String(orden)] || ordenes.fecha;
    const limite = Math.min(Math.max(Number(req.query.limite) || 200, 1), 300);

    const { rows } = await query(
      `${SELECT_EVENTO.replace("FROM eventos e", `, ${distancia} FROM eventos e`)}
       WHERE ${condiciones.join(" AND ")}
       ORDER BY ${ordenSql}
       LIMIT ${limite}`,
      params,
    );
    res.json({ eventos: rows.map(serializar), total: rows.length });
  }),
);

router.get(
  "/eventos/:id",
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) return res.status(400).json({ error: "Evento inválido." });
    const { rows } = await query(
      `${SELECT_EVENTO.replace("FROM eventos e", ", u.nombre AS organizador_nombre FROM eventos e JOIN usuarios u ON u.id = e.organizador_id")}
       WHERE e.id = $1`,
      [id],
    );
    if (!rows[0]) return res.status(404).json({ error: "El evento no existe." });
    res.json({ evento: serializar(rows[0]) });
  }),
);

const fecha = z.coerce.date();

const eventoSchema = z.object({
  titulo: z.string().trim().min(5, "El título debe tener al menos 5 caracteres.").max(140),
  descripcion: z.string().trim().min(20, "Describe el evento en al menos 20 caracteres.").max(4000),
  categoria: z.string().trim().min(2),
  municipio: z.string().trim().min(2, "Escribe el municipio.").max(80),
  lugar: z.string().trim().min(3, "Escribe el lugar.").max(160),
  direccion: z.string().trim().max(200).optional().default(""),
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  inicio: fecha,
  fin: fecha.nullable().optional(),
  aforo: z.coerce.number().int().min(1, "El aforo debe ser mayor que cero.").max(100000),
  precio: z.coerce.number().min(0).max(100000000).default(0),
  imagen_url: z.string().trim().max(500).optional().nullable(),
  estado: z.enum(["borrador", "publicado"]).default("publicado"),
});

async function categoriaId(slug) {
  const { rows } = await query("SELECT id FROM categorias WHERE slug = $1", [slug]);
  if (!rows[0]) {
    const error = new Error("La categoría no existe.");
    error.status = 400;
    throw error;
  }
  return rows[0].id;
}

router.post(
  "/eventos",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const datos = eventoSchema.parse(req.body);
    if (datos.fin && datos.fin < datos.inicio) {
      return res.status(400).json({ error: "La fecha de fin no puede ser anterior al inicio." });
    }
    const catId = await categoriaId(datos.categoria);
    const { rows } = await query(
      `INSERT INTO eventos
         (organizador_id, titulo, descripcion, categoria_id, municipio, lugar, direccion,
          lat, lng, inicio, fin, aforo, precio, imagen_url, estado)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15)
       RETURNING id`,
      [
        req.usuario.id, datos.titulo, datos.descripcion, catId, datos.municipio, datos.lugar,
        datos.direccion || null, datos.lat, datos.lng, datos.inicio, datos.fin || null,
        datos.aforo, datos.precio, datos.imagen_url || null, datos.estado,
      ],
    );
    const creado = await query(`${SELECT_EVENTO} WHERE e.id = $1`, [rows[0].id]);
    res.status(201).json({ evento: serializar(creado.rows[0]) });
  }),
);

router.put(
  "/eventos/:id",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const datos = eventoSchema.parse(req.body);
    if (datos.fin && datos.fin < datos.inicio) {
      return res.status(400).json({ error: "La fecha de fin no puede ser anterior al inicio." });
    }
    const catId = await categoriaId(datos.categoria);
    const actual = await query("SELECT organizador_id FROM eventos WHERE id = $1", [id]);
    if (!actual.rows[0]) return res.status(404).json({ error: "El evento no existe." });
    if (actual.rows[0].organizador_id !== req.usuario.id) {
      return res.status(403).json({ error: "No puedes editar un evento de otro organizador." });
    }
    const { rows } = await query(
      `UPDATE eventos SET
         titulo=$1, descripcion=$2, categoria_id=$3, municipio=$4, lugar=$5, direccion=$6,
         lat=$7, lng=$8, inicio=$9, fin=$10, aforo=$11, precio=$12, imagen_url=$13, estado=$14
       WHERE id=$15 RETURNING id`,
      [
        datos.titulo, datos.descripcion, catId, datos.municipio, datos.lugar,
        datos.direccion || null, datos.lat, datos.lng, datos.inicio, datos.fin || null,
        datos.aforo, datos.precio, datos.imagen_url || null, datos.estado, id,
      ],
    );
    const actualizado = await query(`${SELECT_EVENTO} WHERE e.id = $1`, [rows[0].id]);
    res.json({ evento: serializar(actualizado.rows[0]) });
  }),
);

router.delete(
  "/eventos/:id",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const { rows } = await query(
      "UPDATE eventos SET estado = 'cancelado' WHERE id = $1 AND organizador_id = $2 RETURNING id",
      [id, req.usuario.id],
    );
    if (!rows[0]) return res.status(404).json({ error: "El evento no existe o no es tuyo." });
    res.json({ ok: true });
  }),
);

router.get(
  "/mis-eventos",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `SELECT e.id, e.titulo, e.municipio, e.lugar, e.inicio, e.fin, e.aforo, e.precio,
              e.estado, c.slug AS categoria_slug, c.nombre AS categoria, c.color AS categoria_color,
              COALESCE(rv.reservados, 0)::int AS reservados,
              (e.aforo - COALESCE(rv.reservados, 0))::int AS cupos_disponibles,
              COALESCE(rv.ingresos, 0)::numeric AS ingresos
       FROM eventos e
       JOIN categorias c ON c.id = e.categoria_id
       LEFT JOIN LATERAL (
         SELECT SUM(r.cantidad)::int AS reservados,
                SUM(r.cantidad * e.precio)::numeric AS ingresos
         FROM reservas r
         WHERE r.evento_id = e.id AND r.estado = 'confirmada'
       ) rv ON true
       WHERE e.organizador_id = $1
       ORDER BY e.inicio DESC`,
      [req.usuario.id],
    );
    const eventos = rows.map((f) => ({
      id: f.id,
      titulo: f.titulo,
      municipio: f.municipio,
      lugar: f.lugar,
      inicio: f.inicio,
      fin: f.fin,
      aforo: f.aforo,
      precio: Number(f.precio),
      estado: f.estado,
      categoria: f.categoria_slug,
      categoria_nombre: f.categoria,
      categoria_color: f.categoria_color,
      reservados: f.reservados,
      cupos_disponibles: f.cupos_disponibles,
      ingresos: Number(f.ingresos),
    }));
    const publicados = eventos.filter((e) => e.estado === "publicado");
    const proximo = publicados
      .filter((e) => new Date(e.inicio) > new Date())
      .sort((a, b) => new Date(a.inicio) - new Date(b.inicio))[0] || null;
    res.json({
      eventos,
      resumen: {
        total: eventos.length,
        publicados: publicados.length,
        reservas: eventos.reduce((acc, e) => acc + e.reservados, 0),
        ingresos: eventos.reduce((acc, e) => acc + e.ingresos, 0),
        proximo: proximo ? { id: proximo.id, titulo: proximo.titulo, inicio: proximo.inicio } : null,
      },
    });
  }),
);

router.get(
  "/eventos/:id/asistentes",
  autenticar,
  soloOrganizadores,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const evento = await query("SELECT id, titulo, organizador_id FROM eventos WHERE id = $1", [id]);
    if (!evento.rows[0]) return res.status(404).json({ error: "El evento no existe." });
    if (evento.rows[0].organizador_id !== req.usuario.id) {
      return res.status(403).json({ error: "Solo el organizador puede ver los asistentes." });
    }
    const { rows } = await query(
      `SELECT r.id, r.codigo, r.cantidad, r.estado, r.creado_en, r.cancelada_en,
              u.nombre, u.email
       FROM reservas r
       JOIN usuarios u ON u.id = r.usuario_id
       WHERE r.evento_id = $1
       ORDER BY r.creado_en DESC`,
      [id],
    );
    res.json({
      evento: { id: evento.rows[0].id, titulo: evento.rows[0].titulo },
      reservas: rows.map((r) => ({
        id: r.id,
        codigo: r.codigo,
        cantidad: r.cantidad,
        estado: r.estado,
        creado_en: r.creado_en,
        nombre: r.nombre,
        email: r.email,
      })),
    });
  }),
);

export default router;
