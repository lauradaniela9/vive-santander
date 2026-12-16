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

const aceptacion = (mensaje) =>
  z
    .boolean({ error: mensaje })
    .refine((valor) => valor === true, { error: mensaje });

const registroSchema = z.object({
  nombre: z.string().trim().min(2, "Escribe tu nombre.").max(120),
  email,
  password: z.string().min(8, "La contraseña debe tener al menos 8 caracteres.").max(100),
  rol: z.enum(["visitante", "organizador"]).default("visitante"),
  municipio: z.string().trim().max(80).optional().default(""),
  preferencias: z.array(z.string().trim().max(40)).max(10).optional().default([]),
  acepta_privacidad: aceptacion("Debes aceptar el aviso de privacidad."),
  mayor_edad: aceptacion("Debes confirmar que eres mayor de edad."),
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
      `INSERT INTO usuarios
         (nombre, email, password_hash, rol, municipio, preferencias,
          acepta_privacidad, acepta_privacidad_en, mayor_edad)
       VALUES ($1, $2, $3, $4, $5, $6, true, now(), true)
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

const INTENTOS_MAX = 5;
const VENTANA_MS = 15 * 60 * 1000;
const intentosFallidos = new Map();

function intentosVigentes(clave) {
  const registro = intentosFallidos.get(clave);
  if (!registro) return null;
  if (Date.now() - registro.inicio > VENTANA_MS) {
    intentosFallidos.delete(clave);
    return null;
  }
  return registro;
}

function responderBloqueado(res, registro) {
  const espera = Math.max(1, Math.ceil((registro.inicio + VENTANA_MS - Date.now()) / 1000));
  res.set("Retry-After", String(espera));
  return res.status(429).json({
    error: "Demasiados intentos fallidos. Espera 15 minutos e inténtalo de nuevo.",
  });
}

router.post(
  "/login",
  asyncHandler(async (req, res) => {
    const datos = loginSchema.parse(req.body);
    const clave = `${req.ip}|${datos.email}`;
    const registro = intentosVigentes(clave);
    if (registro && registro.cuenta >= INTENTOS_MAX) {
      return responderBloqueado(res, registro);
    }

    const { rows } = await query(
      `SELECT id, nombre, email, password_hash, rol, municipio, preferencias
       FROM usuarios WHERE lower(email) = $1`,
      [datos.email],
    );
    const usuario = rows[0];
    if (!usuario || !(await bcrypt.compare(datos.password, usuario.password_hash))) {
      const actual = registro ?? { inicio: Date.now(), cuenta: 0 };
      actual.cuenta += 1;
      intentosFallidos.set(clave, actual);
      if (intentosFallidos.size > 1000) {
        for (const [k, v] of intentosFallidos) {
          if (Date.now() - v.inicio > VENTANA_MS) intentosFallidos.delete(k);
        }
      }
      if (actual.cuenta >= INTENTOS_MAX) return responderBloqueado(res, actual);
      return res.status(401).json({ error: "Correo o contraseña incorrectos." });
    }
    intentosFallidos.delete(clave);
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

router.delete(
  "/perfil",
  autenticar,
  asyncHandler(async (req, res) => {
    await query("DELETE FROM usuarios WHERE id = $1", [req.usuario.id]);
    res.json({ ok: true, mensaje: "Cuenta y datos personales eliminados." });
  }),
);

export default router;
