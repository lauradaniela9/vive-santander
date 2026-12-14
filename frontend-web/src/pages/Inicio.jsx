import { Link } from "react-router-dom";
import { useAuth } from "../auth.jsx";

const beneficios = [
  {
    titulo: "Publica en minutos",
    texto:
      "Crea el evento con fecha, lugar, aforo y precio. Mientras más claro el plan, más reservas recibe.",
  },
  {
    titulo: "Aforo bajo control",
    texto:
      "Cada reserva descuenta cupo en tiempo real. Un evento lleno deja de aceptar inscripciones sin que tengas que vigilarlo.",
  },
  {
    titulo: "Asistentes y códigos",
    texto:
      "Consulta quién se inscribió, con cuántos cupos y el código único que presenta el día del evento.",
  },
];

const pasos = [
  {
    numero: "1",
    titulo: "Crea tu cuenta de organizador",
    texto: "Solo necesitas nombre, municipio, correo y contraseña.",
  },
  {
    numero: "2",
    titulo: "Publica tu evento",
    texto: "Define fecha, lugar en el mapa de Santander, aforo y precio.",
  },
  {
    numero: "3",
    titulo: "Sigue las reservas",
    texto: "El panel te muestra ocupación, ingresos estimados y la lista de asistentes.",
  },
];

export default function Inicio() {
  const { usuario } = useAuth();

  return (
    <>
      <section className="hero">
        <div className="hero-interna">
          <span className="hero-etiqueta">Para organizadores</span>
          <h1>La agenda de Santander se organiza desde aquí</h1>
          <p>
            Publica tus eventos culturales y turísticos, controla el aforo y conoce a tu público.
            Los visitantes los descubren y reservan desde la aplicación móvil.
          </p>
          <div className="portada-acciones">
            {usuario ? (
              <Link className="boton boton-acento boton-grande" to="/panel">
                Ir a mi panel
              </Link>
            ) : (
              <>
                <Link className="boton boton-acento boton-grande" to="/registro">
                  Crear cuenta de organizador
                </Link>
                <Link className="boton boton-claro boton-grande" to="/ingresar">
                  Ingresar
                </Link>
              </>
            )}
          </div>
          <p className="portada-nota">
            ¿Buscas eventos para asistir? La aplicación móvil Vive Santander es para visitantes:
            allí exploras el mapa, recibes recomendaciones y reservas tu cupo.
          </p>
        </div>
      </section>

      <section className="seccion portada">
        <div className="portada-beneficios">
          {beneficios.map((b) => (
            <article className="portada-tarjeta" key={b.titulo}>
              <h2>{b.titulo}</h2>
              <p>{b.texto}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="seccion portada" id="como-funciona">
        <div className="seccion-titulo">
          <span className="sobretitulo">Cómo funciona</span>
          <h2>Tres pasos para tener tu evento en la agenda</h2>
        </div>
        <div className="portada-pasos">
          {pasos.map((p) => (
            <article className="portada-paso" key={p.numero}>
              <span className="portada-numero">{p.numero}</span>
              <h3>{p.titulo}</h3>
              <p>{p.texto}</p>
            </article>
          ))}
        </div>
        <div className="portada-cierre">
          <p>
            Esta versión web es exclusiva para organizadores. La aplicación móvil es la puerta de
            entrada de los visitantes.
          </p>
          {!usuario && (
            <Link className="boton boton-primario" to="/registro">
              Empezar ahora
            </Link>
          )}
        </div>
      </section>
    </>
  );
}
