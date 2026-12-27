import { useState } from "react";
import { Link, NavLink, useNavigate } from "react-router-dom";
import { useAuth } from "../auth.jsx";

const claseNav = ({ isActive }) => `nav-enlace${isActive ? " activo" : ""}`;

export default function Header() {
  const { usuario, salir } = useAuth();
  const [abierto, setAbierto] = useState(false);
  const navegar = useNavigate();

  function cerrarSesion() {
    salir();
    setAbierto(false);
    navegar("/");
  }

  return (
    <header className="cabecera">
      <div className="cabecera-interna">
        <Link to="/" className="marca" onClick={() => setAbierto(false)}>
          <span className="marca-icono" aria-hidden="true">
            <svg viewBox="0 0 64 64" width="34" height="34">
              <rect width="64" height="64" rx="14" fill="#123B5D" />
              <circle cx="44" cy="20" r="7" fill="#F7B733" />
              <path d="M8 48l13-18 9 12 7-9 19 15z" fill="#E8F2FA" />
            </svg>
          </span>
          <span className="marca-texto">
            <strong>Vive Santander</strong>
            <small>Panel para organizadores</small>
          </span>
        </Link>

        <button
          type="button"
          className="menu-boton"
          aria-expanded={abierto}
          aria-label="Abrir menú"
          onClick={() => setAbierto((v) => !v)}
        >
          <span />
          <span />
          <span />
        </button>

        <div className={`cabecera-derecha${abierto ? " abierto" : ""}`}>
          <nav className="nav" aria-label="Principal">
            {usuario ? (
              <>
                <NavLink to="/panel" className={claseNav} onClick={() => setAbierto(false)}>
                  Panel
                </NavLink>
                <NavLink to="/panel/nuevo" className={claseNav} onClick={() => setAbierto(false)}>
                  Nuevo evento
                </NavLink>
                <NavLink to="/panel/lugares" className={claseNav} onClick={() => setAbierto(false)}>
                  Lugares
                </NavLink>
              </>
            ) : (
              <a className="nav-enlace" href="#como-funciona" onClick={() => setAbierto(false)}>
                Cómo funciona
              </a>
            )}
          </nav>

          <div className="cuenta">
            {usuario ? (
              <>
                <span className="cuenta-nombre" title={usuario.email}>
                  <span className="avatar">{usuario.nombre.charAt(0).toUpperCase()}</span>
                  <span>
                    {usuario.nombre.split(" ")[0]}
                    <small>organizador</small>
                  </span>
                </span>
                <button type="button" className="boton boton-fantasma" onClick={cerrarSesion}>
                  Salir
                </button>
              </>
            ) : (
              <>
                <Link className="boton boton-fantasma" to="/ingresar" onClick={() => setAbierto(false)}>
                  Ingresar
                </Link>
                <Link className="boton boton-primario" to="/registro" onClick={() => setAbierto(false)}>
                  Crear cuenta
                </Link>
              </>
            )}
          </div>
        </div>
      </div>
    </header>
  );
}
