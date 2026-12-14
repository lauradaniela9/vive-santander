import { useState } from "react";
import { Link, Navigate, useNavigate, useSearchParams } from "react-router-dom";
import { useAuth } from "../auth.jsx";

export default function Ingresar() {
  const { usuario, ingresar, salir } = useAuth();
  const navegar = useNavigate();
  const [params] = useSearchParams();
  const volver = params.get("volver") || "";
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [enviando, setEnviando] = useState(false);

  if (usuario) return <Navigate to={volver || "/panel"} replace />;

  async function enviar(e) {
    e.preventDefault();
    setEnviando(true);
    setError("");
    try {
      const persona = await ingresar(email.trim(), password);
      if (persona.rol !== "organizador") {
        salir();
        setError(
          "Esta versión web es para organizadores. Si eres visitante, usa la aplicación móvil Vive Santander.",
        );
        return;
      }
      navegar(volver || "/panel", { replace: true });
    } catch (err) {
      setError(err.message);
    } finally {
      setEnviando(false);
    }
  }

  function usarDemo() {
    setEmail("organizador@vive.test");
    setPassword("Demo1234");
    setError("");
  }

  return (
    <section className="seccion auth">
      <div className="auth-tarjeta">
        <span className="auth-etiqueta">Panel del organizador</span>
        <h1>Ingresa a Vive Santander</h1>
        <p className="auth-intro">
          Administra tus eventos publicados, controla el aforo y revisa las reservas que recibes.
        </p>

        <form onSubmit={enviar} className="formulario">
          <label>
            Correo electrónico
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="tu@correo.com"
              autoComplete="email"
              required
            />
          </label>
          <label>
            Contraseña
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••"
              autoComplete="current-password"
              required
            />
          </label>
          {error && <div className="alerta alerta-error">{error}</div>}
          <button type="submit" className="boton boton-primario boton-ancho boton-grande" disabled={enviando}>
            {enviando ? "Entrando…" : "Entrar"}
          </button>
        </form>

        <p className="auth-cambio">
          ¿Aún no tienes cuenta de organizador?{" "}
          <Link to={`/registro${volver ? `?volver=${encodeURIComponent(volver)}` : ""}`}>
            Crear una cuenta
          </Link>
        </p>

        <div className="demo">
          <span>Cuenta de demostración</span>
          <div className="demo-botones">
            <button type="button" onClick={usarDemo}>
              Organizador
            </button>
          </div>
          <small>organizador@vive.test · Contraseña: Demo1234 · se llena sola al elegir</small>
        </div>
      </div>
    </section>
  );
}
