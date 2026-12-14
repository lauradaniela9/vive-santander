import { Router } from "express";
import bcrypt from "bcryptjs";
import { z } from "zod";
import { query } from "../db.js";
import { autenticar, firmarToken, usuarioPublico } from "../auth.js";
import { asyncHandler } from "../utils.js";

const router = Router();

const email = z
  .string()
  .trim()
  .toLowerCase()
  .regex(/^[^@\s]+@[^@\s]+\.[^@\s]+$/, "Escribe un correo válido.");

const registroSchema = z.object({
  nombre: z.string().trim().min(2, "Escribe tu nombre.").max(120),
  email,
  password: z.string().min(8, "La contraseña debe tener al menos 8 caracteres.").max(100),
  rol: z.enum(["visitante", "organizador"]).default("visitante"),
  municipio: z.string().trim().max(80).optional().default(""),
  preferencias: z.array(z.string().trim().max(40)).max(10).optional().default([]),
});

router.post(
  "/registro",
  asyncHandler(async (req, res) => {
    const datos = registroSchema.parse(req.body);
    const existe = await query("SELECT 1 FROM usuarios WHERE lower(email) = $1", [datos.email]);
    if (existe.rowCount > 0) {
      return res.status(409).json({ error: "Ese correo ya tiene una cuenta." });
    }
    const hash = await bcrypt.hash(datos.password, 10);
    const { rows } = await query(
      `INSERT INTO usuarios (nombre, email, password_hash, rol, municipio, preferencias)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, nombre, email, rol, municipio, preferencias`,
      [datos.nombre, datos.email, hash, datos.rol, datos.municipio, datos.preferencias],
    );
    res.status(201).json({ token: firmarToken(rows[0]), usuario: usuarioPublico(rows[0]) });
  }),
);

const loginSchema = z.object({
  email,
  password: z.string().min(1, "Escribe tu contraseña."),
});

router.post(
  "/login",
  asyncHandler(async (req, res) => {
    const datos = loginSchema.parse(req.body);
    const { rows } = await query(
      `SELECT id, nombre, email, password_hash, rol, municipio, preferencias
       FROM usuarios WHERE lower(email) = $1`,
      [datos.email],
    );
    const usuario = rows[0];
    if (!usuario || !(await bcrypt.compare(datos.password, usuario.password_hash))) {
      return res.status(401).json({ error: "Correo o contraseña incorrectos." });
    }
    res.json({ token: firmarToken(usuario), usuario: usuarioPublico(usuario) });
  }),
);

router.get(
  "/perfil",
  autenticar,
  asyncHandler(async (req, res) => {
    res.json({ usuario: usuarioPublico(req.usuario) });
  }),
);

const perfilSchema = z.object({
  nombre: z.string().trim().min(2).max(120).optional(),
  municipio: z.string().trim().max(80).optional(),
  preferencias: z.array(z.string().trim().max(40)).max(10).optional(),
});

router.put(
  "/perfil",
  autenticar,
  asyncHandler(async (req, res) => {
    const datos = perfilSchema.parse(req.body);
    const { rows } = await query(
      `UPDATE usuarios SET
         nombre = COALESCE($1, nombre),
         municipio = COALESCE($2, municipio),
         preferencias = COALESCE($3, preferencias)
       WHERE id = $4
       RETURNING id, nombre, email, rol, municipio, preferencias`,
      [datos.nombre ?? null, datos.municipio ?? null, datos.preferencias ?? null, req.usuario.id],
    );
    res.json({ usuario: usuarioPublico(rows[0]) });
  }),
);

export default router;
