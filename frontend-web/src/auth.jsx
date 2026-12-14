import { createContext, useContext, useEffect, useState } from "react";
import { api, guardarToken, obtenerToken } from "./api.js";

const Contexto = createContext(null);

export function ProveedorAuth({ children }) {
  const [usuario, setUsuario] = useState(null);
  const [cargando, setCargando] = useState(true);

  useEffect(() => {
    if (!obtenerToken()) {
      setCargando(false);
      return;
    }
    api("/auth/perfil")
      .then((datos) => {
        if (datos.usuario?.rol !== "organizador") {
          guardarToken(null);
          return;
        }
        setUsuario(datos.usuario);
      })
      .catch(() => guardarToken(null))
      .finally(() => setCargando(false));
  }, []);

  async function ingresar(email, password) {
    const datos = await api("/auth/login", { method: "POST", body: { email, password } });
    guardarToken(datos.token);
    setUsuario(datos.usuario);
    return datos.usuario;
  }

  async function registrar(datos) {
    const respuesta = await api("/auth/registro", {
      method: "POST",
      body: datos,
      token: null,
    });
    guardarToken(respuesta.token);
    setUsuario(respuesta.usuario);
    return respuesta.usuario;
  }

  function salir() {
    guardarToken(null);
    setUsuario(null);
  }

  async function actualizarPerfil(datos) {
    const respuesta = await api("/auth/perfil", { method: "PUT", body: datos });
    setUsuario(respuesta.usuario);
    return respuesta.usuario;
  }

  return (
    <Contexto.Provider value={{ usuario, cargando, ingresar, registrar, salir, actualizarPerfil }}>
      {children}
    </Contexto.Provider>
  );
}

export const useAuth = () => useContext(Contexto);
