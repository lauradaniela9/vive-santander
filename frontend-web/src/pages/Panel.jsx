import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { api } from "../api.js";
import { useAuth } from "../auth.jsx";
import { fechaLarga, precio } from "../format.js";

const formatoMoneda = new Intl.NumberFormat("es-CO", {
  style: "currency",
  currency: "COP",
  maximumFractionDigits: 0,
});

export default function Panel() {
  const { usuario } = useAuth();
  const [datos, setDatos] = useState(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");
  const [cancelando, setCancelando] = useState(null);

  useEffect(() => {
    api("/mis-eventos")
      .then(setDatos)
      .catch((err) => setError(err.message))
      .finally(() => setCargando(false));
  }, []);

  async function cancelar(evento) {
    const seguro = window.confirm(
      `¿Cancelar "${evento.titulo}"? Dejará de aparecer en la agenda pública y no aceptará reservas nuevas.`,
    );
    if (!seguro) return;
    setCancelando(evento.id);
    try {
      await api(`/eventos/${evento.id}`, { method: "DELETE" });
      setDatos((actual) => ({
        ...actual,
        eventos: actual.eventos.map((e) =>
          e.id === evento.id ? { ...e, estado: "cancelado" } : e,
        ),
      }));
    } catch (err) {
      setError(err.message);
    } finally {
      setCancelando(null);
    }
  }

  if (cargando) {
    return (
      <section className="seccion">
        <div className="cargando-pagina">Cargando tu panel…</div>
      </section>
    );
  }

  const eventos = datos?.eventos || [];
  const resumen = datos?.resumen;

  return (
    <section className="seccion">
      <div className="pagina-cabecera">
        <div>
          <span className="sobretitulo">Panel del organizador</span>
          <h1>Hola, {usuario?.nombre.split(" ")[0]}</h1>
          <p>Publica eventos, controla cupos y revisa quién se ha inscrito.</p>
        </div>
        <div className="acciones-cabecera">
          <Link className="boton boton-fantasma" to="/panel/lugares">
            Lugares turísticos
          </Link>
          <Link className="boton boton-primario" to="/panel/nuevo">
            + Nuevo evento
          </Link>
        </div>
      </div>

      {error && <div className="alerta alerta-error">{error}</div>}

      <div className="metricas">
        <div className="metrica">
          <span>Eventos publicados</span>
          <strong>{resumen?.publicados ?? 0}</strong>
          <small>de {resumen?.total ?? 0} en total</small>
        </div>
        <div className="metrica">
          <span>Cupos reservados</span>
          <strong>{resumen?.reservas ?? 0}</strong>
          <small>reservas confirmadas</small>
        </div>
        <div className="metrica">
          <span>Ingresos estimados</span>
          <strong>{formatoMoneda.format(resumen?.ingresos ?? 0)}</strong>
          <small>según precio actual</small>
        </div>
        <div className="metrica metrica-proxima">
          <span>Próximo evento</span>
          <strong>{resumen?.proximo?.titulo || "Sin eventos próximos"}</strong>
          <small>{resumen?.proximo ? fechaLarga(resumen.proximo.inicio) : "Crea uno nuevo"}</small>
        </div>
      </div>

      <div className="tabla-envoltura">
        <table className="tabla">
          <thead>
            <tr>
              <th>Evento</th>
              <th>Fecha</th>
              <th>Ocupación</th>
              <th>Ingresos</th>
              <th>Estado</th>
              <th aria-label="Acciones" />
            </tr>
          </thead>
          <tbody>
            {eventos.length === 0 && (
              <tr>
                <td colSpan={6}>
                  <div className="estado-vacio compacto">
                    <p>Aún no has creado eventos.</p>
                    <Link className="boton boton-primario" to="/panel/nuevo">
                      Crear el primero
                    </Link>
                  </div>
                </td>
              </tr>
            )}
            {eventos.map((evento) => {
              const ocupacion = Math.min(
                100,
                Math.round((evento.reservados / evento.aforo) * 100),
              );
              return (
                <tr key={evento.id}>
                  <td>
                    <strong>{evento.titulo}</strong>
                    <small>
                      {evento.lugar} · {evento.municipio}
                    </small>
                  </td>
                  <td>{fechaLarga(evento.inicio)}</td>
                  <td>
                    <div className="ocupacion-tabla">
                      <span>
                        {evento.reservados}/{evento.aforo}
                      </span>
                      <div className="barra">
                        <span
                          style={{
                            width: `${ocupacion}%`,
                            background: ocupacion >= 85 ? "#D97706" : evento.categoria_color,
                          }}
                        />
                      </div>
                    </div>
                  </td>
                  <td>{precio(evento.ingresos)}</td>
                  <td>
                    <span
                      className={`sello ${
                        evento.estado === "publicado"
                          ? "sello-verde"
                          : evento.estado === "cancelado"
                            ? "sello-rojo"
                            : "sello-gris"
                      }`}
                    >
                      {evento.estado}
                    </span>
                  </td>
                  <td>
                    <div className="acciones-tabla">
                      <Link className="enlace-accion" to={`/panel/evento/${evento.id}`}>
                        Editar
                      </Link>
                      <Link
                        className="enlace-accion"
                        to={`/panel/evento/${evento.id}/asistentes`}
                      >
                        Asistentes
                      </Link>
                      {evento.estado !== "cancelado" && (
                        <button
                          type="button"
                          className="enlace-accion peligro"
                          onClick={() => cancelar(evento)}
                          disabled={cancelando === evento.id}
                        >
                          {cancelando === evento.id ? "Cancelando…" : "Cancelar"}
                        </button>
                      )}
                    </div>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </section>
  );
}
