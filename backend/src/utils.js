export const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

const ALFABETO = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

export function generarCodigo(prefijo = "VS") {
  let cuerpo = "";
  for (let i = 0; i < 6; i += 1) {
    cuerpo += ALFABETO[Math.floor(Math.random() * ALFABETO.length)];
  }
  return `${prefijo}-${cuerpo}`;
}

export function fechaISO(valor) {
  if (!valor) return null;
  return valor instanceof Date ? valor.toISOString() : new Date(valor).toISOString();
}
