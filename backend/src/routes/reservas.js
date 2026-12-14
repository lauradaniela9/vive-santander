import { Router } from "express";
import { z } from "zod";
import { query, withTransaction } from "../db.js";
import { autenticar } from "../auth.js";
import { asyncHandler, generarCodigo } from "../utils.js";

const router = Router();

const reservaSchema = z.object({
  cantidad: z.coerce.number().int().min(1, "Reserva al menos un cupo.").max(10, "Máximo 10 cupos por reserva."),
});

router.post(
  "/eventos/:id/reservas",
  autenticar,
  asyncHandler(async (req, res) => {
    const eventoId = Number(req.params.id);
    const { cantidad } = reservaSchema.parse(req.body);
    if (!Number.isInteger(eventoId)) return res.status(400).json({ error: "Evento inválido." });

    const resultado = await withTransaction(async (client) => {
      const { rows } = await client.query(
        `SELECT id, titulo, inicio, aforo, estado, organizador_id
         FROM eventos WHERE id = $1 FOR UPDATE`,
        [eventoId],
      );
      const evento = rows[0];
      if (!evento) {
        const error = new Error("El evento no existe.");
        error.status = 404;
        throw error;
      }
      if (evento.estado !== "publicado") {
        const error = new Error("Este evento no está recibiendo reservas.");
        error.status = 409;
        throw error;
      }
      if (new Date(evento.inicio) <= new Date()) {
        const error = new Error("El evento ya pasó.");
        error.status = 409;
        throw error;
      }
      if (evento.organizador_id === req.usuario.id) {
        const error = new Error("No puedes reservar un evento que tú organizas.");
        error.status = 400;
        throw error;
      }

      const ocupado = await client.query(
        `SELECT COALESCE(SUM(cantidad), 0)::int AS total
         FROM reservas WHERE evento_id = $1 AND estado = 'confirmada'`,
        [eventoId],
      );
      const reservados = ocupado.rows[0].total;
      if (reservados + cantidad > evento.aforo) {
        const libres = Math.max(evento.aforo - reservados, 0);
        const error = new Error(
          libres === 0
            ? "El evento está lleno."
            : `Solo quedan ${libres} cupos disponibles.`,
        );
        error.status = 409;
        throw error;
      }

      const previa = await client.query(
        `SELECT 1 FROM reservas
         WHERE evento_id = $1 AND usuario_id = $2 AND estado = 'confirmada'`,
        [eventoId, req.usuario.id],
      );
      if (previa.rowCount > 0) {
        const error = new Error("Ya tienes una reserva activa para este evento.");
        error.status = 409;
        throw error;
      }

      let reserva = null;
      for (let intento = 0; intento < 5 && !reserva; intento += 1) {
        try {
          const insert = await client.query(
            `INSERT INTO reservas (evento_id, usuario_id, cantidad, codigo)
             VALUES ($1, $2, $3, $4)
             RETURNING id, codigo, cantidad, estado, creado_en`,
            [eventoId, req.usuario.id, cantidad, generarCodigo()],
          );
          reserva = insert.rows[0];
        } catch (error) {
          if (error.code !== "23505" || !String(error.constraint || "").includes("codigo")) {
            throw error;
          }
        }
      }
      if (!reserva) {
        const error = new Error("No se pudo generar el código de la reserva. Intenta de nuevo.");
        error.status = 500;
        throw error;
      }
      return { reserva, cupos: evento.aforo - reservados - cantidad, evento };
    });

    res.status(201).json({
      reserva: {
        id: resultado.reserva.id,
        codigo: resultado.reserva.codigo,
        cantidad: resultado.reserva.cantidad,
        estado: resultado.reserva.estado,
        creado_en: resultado.reserva.creado_en,
        evento: {
          id: resultado.evento.id,
          titulo: resultado.evento.titulo,
          inicio: resultado.evento.inicio,
        },
      },
      cupos_disponibles: resultado.cupos,
    });
  }),
);

router.get(
  "/mis-reservas",
  autenticar,
  asyncHandler(async (req, res) => {
    const { rows } = await query(
      `SELECT r.id, r.codigo, r.cantidad, r.estado, r.creado_en, r.cancelada_en,
              e.id AS evento_id, e.titulo, e.municipio, e.lugar, e.direccion,
              e.inicio, e.fin, e.precio, e.estado AS evento_estado,
              c.nombre AS categoria, c.slug AS categoria_slug, c.color AS categoria_color
       FROM reservas r
       JOIN eventos e ON e.id = r.evento_id
       JOIN categorias c ON c.id = e.categoria_id
       WHERE r.usuario_id = $1
       ORDER BY r.creado_en DESC`,
      [req.usuario.id],
    );
    res.json({
      reservas: rows.map((r) => ({
        id: r.id,
        codigo: r.codigo,
        cantidad: r.cantidad,
        estado: r.estado,
        creado_en: r.creado_en,
        evento: {
          id: r.evento_id,
          titulo: r.titulo,
          municipio: r.municipio,
          lugar: r.lugar,
          direccion: r.direccion,
          inicio: r.inicio,
          fin: r.fin,
          precio: Number(r.precio),
          estado: r.evento_estado,
          categoria: r.categoria_slug,
          categoria_nombre: r.categoria,
          categoria_color: r.categoria_color,
        },
      })),
    });
  }),
);

router.delete(
  "/reservas/:id",
  autenticar,
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const { rows } = await query(
      `SELECT r.id, r.estado, e.inicio
       FROM reservas r JOIN eventos e ON e.id = r.evento_id
       WHERE r.id = $1 AND r.usuario_id = $2`,
      [id, req.usuario.id],
    );
    const reserva = rows[0];
    if (!reserva) return res.status(404).json({ error: "La reserva no existe." });
    if (reserva.estado !== "confirmada") {
      return res.status(409).json({ error: "Esta reserva ya está cancelada." });
    }
    if (new Date(reserva.inicio) <= new Date()) {
      return res.status(409).json({ error: "No puedes cancelar un evento que ya pasó." });
    }
    await query(
      "UPDATE reservas SET estado = 'cancelada', cancelada_en = now() WHERE id = $1",
      [id],
    );
    res.json({ ok: true });
  }),
);

export default router;
