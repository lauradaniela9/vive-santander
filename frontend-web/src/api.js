const CLAVE = "vive_santander_token";
const BASE = import.meta.env.VITE_API_URL || "";

export const obtenerToken = () => localStorage.getItem(CLAVE);

export function guardarToken(token) {
  if (token) localStorage.setItem(CLAVE, token);
  else localStorage.removeItem(CLAVE);
}

export async function api(ruta, { method = "GET", body, token = obtenerToken() } = {}) {
  const respuesta = await fetch(`${BASE}/api${ruta}`, {
    method,
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  const datos = await respuesta.json().catch(() => ({}));
  if (!respuesta.ok) {
    const error = new Error(datos.error || "No se pudo completar la solicitud.");
    error.status = respuesta.status;
    throw error;
  }
  return datos;
}
