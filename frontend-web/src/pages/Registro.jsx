import { useState } from "react";
import { Link, Navigate, useNavigate, useSearchParams } from "react-router-dom";
import { useAuth } from "../auth.jsx";
import { MUNICIPIOS } from "../municipios.js";

export default function Registro() {
  const { usuario, registrar } = useAuth();
  const navegar = useNavigate();
  const [params] = useSearchParams();
  const volver = params.get("volver") || "";
  const [nombre, setNombre] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [municipio, setMunicipio] = useState("");
  const [aceptaPrivacidad, setAceptaPrivacidad] = useState(false);
  const [mayorEdad, setMayorEdad] = useState(false);
  const [error, setError] = useState("");
  const [enviando, setEnviando] = useState(false);

  if (usuario) return <Navigate to={volver || "/panel"} replace />;

  async function enviar(e) {
    e.preventDefault();
    setError("");
    if (!aceptaPrivacidad) {
      setError("Debes aceptar el aviso de privacidad.");
      return;
    }
    if (!mayorEdad) {
      setError("Debes confirmar que eres mayor de edad.");
      return;
    }
    setEnviando(true);
    try {
      await registrar({
        nombre: nombre.trim(),
        email: email.trim(),
        password,
        rol: "organizador",
        municipio: municipio.trim(),
        preferencias: [],
        acepta_privacidad: aceptaPrivacidad,
        mayor_edad: mayorEdad,
      });
      navegar(volver || "/panel", { replace: true });
    } catch (err) {
      setError(err.message);
    } finally {
      setEnviando(false);
    }
  }

  return (
    <section className="seccion auth">
      <div className="auth-tarjeta auth-ancha">
        <span className="auth-etiqueta">Cuenta de organizador</span>
        <h1>Crea tu cuenta</h1>
        <p className="auth-intro">
          Con tu cuenta de organizador publicas tus eventos culturales y turísticos, controlas el
          aforo y ves las reservas que recibes. Los visitantes te encuentran desde la aplicación
          móvil.
        </p>

        <form onSubmit={enviar} className="formulario">
          <div className="form-fila">
            <label>
              Nombre completo
              <input
                value={nombre}
                onChange={(e) => setNombre(e.target.value)}
                placeholder="Laura Galvis"
                autoComplete="name"
                required
              />
            </label>
            <label>
              Municipio
              <input
                value={municipio}
                onChange={(e) => setMunicipio(e.target.value)}
                placeholder="San Gil"
                list="lista-municipios"
                autoComplete="address-level2"
              />
              <datalist id="lista-municipios">
                {MUNICIPIOS.map((m) => (
                  <option key={m.nombre} value={m.nombre} />
                ))}
              </datalist>
            </label>
          </div>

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
              placeholder="Mínimo 8 caracteres"
              autoComplete="new-password"
              minLength={8}
              required
            />
          </label>

          <label className="casilla">
            <input
              type="checkbox"
              checked={aceptaPrivacidad}
              onChange={(e) => setAceptaPrivacidad(e.target.checked)}
            />
            <span>
              Acepto el aviso de privacidad: mis datos se tratan para gestionar mi cuenta, mis
              eventos y las reservas que reciba, conforme a la Ley 1581 de 2012.
            </span>
          </label>

          <label className="casilla">
            <input
              type="checkbox"
              checked={mayorEdad}
              onChange={(e) => setMayorEdad(e.target.checked)}
            />
            <span>Confirmo que soy mayor de 18 años.</span>
          </label>

          {error && <div className="alerta alerta-error">{error}</div>}

          <button type="submit" className="boton boton-primario boton-ancho boton-grande" disabled={enviando}>
            {enviando ? "Creando cuenta…" : "Crear mi cuenta"}
          </button>
          <p className="legal">No publicamos tu correo ni compartimos tus datos con terceros.</p>
        </form>

        <p className="auth-cambio">
          ¿Ya tienes cuenta?{" "}
          <Link to={`/ingresar${volver ? `?volver=${encodeURIComponent(volver)}` : ""}`}>Ingresar</Link>
        </p>
      </div>
    </section>
  );
}
