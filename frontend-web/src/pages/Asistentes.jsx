import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { api } from "../api.js";
import { fechaLarga } from "../format.js";

export default function Asistentes() {
  const { id } = useParams();
  const [datos, setDatos] = useState(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    api(`/eventos/${id}/asistentes`)
      .then(setDatos)
      .catch((err) => setError(err.message))
      .finally(() => setCargando(false));
  }, [id]);

  if (cargando) {
    return (
      <section className="seccion">
        <div className="cargando-pagina">Cargando asistentes…</div>
      </section>
    );
  }

  if (error) {
    return (
      <section className="seccion">
        <div className="estado-vacio">
          <h1>No pudimos abrir los asistentes</h1>
          <p>{error}</p>
          <Link className="boton boton-primario" to="/panel">
            Volver al panel
          </Link>
        </div>
      </section>
    );
  }

  const reservas = datos?.reservas || [];
  const confirmadas = reservas.filter((r) => r.estado === "confirmada");
  const cupos = confirmadas.reduce((total, r) => total + r.cantidad, 0);

  return (
    <section className="seccion">
      <nav className="migas" aria-label="Ruta">
        <Link to="/panel">Panel</Link>
        <span>/</span>
        <span>Asistentes</span>
      </nav>

      <div className="pagina-cabecera">
        <div>
          <span className="sobretitulo">Lista de inscritos</span>
          <h1>{datos?.evento.titulo}</h1>
          <p>
            {confirmadas.length} reservas confirmadas · {cupos} cupos ocupados
          </p>
        </div>
        <div className="acciones-cabecera">
          <Link className="boton boton-fantasma" to={`/evento/${id}`}>
            Ver evento público
          </Link>
          <Link className="boton boton-primario" to={`/panel/evento/${id}`}>
            Editar evento
          </Link>
        </div>
      </div>

      <div className="tabla-envoltura">
        <table className="tabla">
          <thead>
            <tr>
              <th>Código</th>
              <th>Persona</th>
              <th>Correo</th>
              <th>Cupos</th>
              <th>Reservó el</th>
              <th>Estado</th>
            </tr>
          </thead>
          <tbody>
            {reservas.length === 0 && (
              <tr>
                <td colSpan={6}>
                  <div className="estado-vacio compacto">
                    <p>Todavía no hay reservas para este evento.</p>
                  </div>
                </td>
              </tr>
            )}
            {reservas.map((reserva) => (
              <tr key={reserva.id}>
                <td>
                  <strong className="codigo">{reserva.codigo}</strong>
                </td>
                <td>{reserva.nombre}</td>
                <td>{reserva.email}</td>
                <td>{reserva.cantidad}</td>
                <td>{fechaLarga(reserva.creado_en)}</td>
                <td>
                  <span
                    className={`sello ${reserva.estado === "confirmada" ? "sello-verde" : "sello-gris"}`}
                  >
                    {reserva.estado}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="nota">
        Los datos personales de los asistentes se usan solo para gestionar este evento (Ley 1581 de
        2012). No los compartas ni los publiques.
      </p>
    </section>
  );
}
