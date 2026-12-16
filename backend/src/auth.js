import jwt from "jsonwebtoken";
import { query } from "./db.js";

const SECRET = process.env.JWT_SECRET;
if (!SECRET) {
  throw new Error("Falta JWT_SECRET en las variables de entorno.");
}
const EXPIRA = process.env.JWT_EXPIRA || "2h";

export function firmarToken(usuario) {
  return jwt.sign({ sub: usuario.id, rol: usuario.rol }, SECRET, { expiresIn: EXPIRA });
}

export function usuarioPublico(row) {
  return {
    id: row.id,
    nombre: row.nombre,
    email: row.email,
    rol: row.rol,
    municipio: row.municipio,
    preferencias: row.preferencias,
  };
}

export async function autenticar(req, res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: "Necesitas iniciar sesión." });
  }
  try {
    const payload = jwt.verify(token, SECRET);
    const { rows } = await query(
      "SELECT id, nombre, email, rol, municipio, preferencias FROM usuarios WHERE id = $1",
      [payload.sub],
    );
    if (!rows[0]) {
      return res.status(401).json({ error: "La sesión ya no es válida." });
    }
    req.usuario = rows[0];
    next();
  } catch {
    return res.status(401).json({ error: "La sesión expiró. Vuelve a entrar." });
  }
}

export async function autenticarOpcional(req, _res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : null;
  if (!token) return next();
  try {
    const payload = jwt.verify(token, SECRET);
    const { rows } = await query(
      "SELECT id, nombre, email, rol, municipio, preferencias FROM usuarios WHERE id = $1",
      [payload.sub],
    );
    req.usuario = rows[0] || null;
  } catch {
    req.usuario = null;
  }
  next();
}

export function soloOrganizadores(req, res, next) {
  if (req.usuario?.rol !== "organizador") {
    return res.status(403).json({ error: "Esta acción es solo para organizadores." });
  }
  next();
}
