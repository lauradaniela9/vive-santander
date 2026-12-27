import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { api } from "../api.js";
import { nombreTematica } from "../tematicas.js";

export default function Lugares() {
  const [lugares, setLugares] = useState([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");
  const [ocupado, setOcupado] = useState(null);

  useEffect(() => {
    api("/mis-lugares")
      .then((datos) => setLugares(datos.lugares || []))
      .catch((err) => setError(err.message))
      .finally(() => setCargando(false));
  }, []);

  async function alternarActivo(lugar) {
    setOcupado(lugar.id);
    setError("");
    try {
      const { lugar: actualizado } = await api(`/lugares/${lugar.id}`, {
        method: "PUT",
        body: {
          nombre: lugar.nombre,
          descripcion: lugar.descripcion,
          municipio: lugar.municipio,
          tematica: lugar.tematica,
          lat: lugar.lat,
          lng: lugar.lng,
          imagen_url: lugar.imagen_url,
          fuente: lugar.fuente,
          fuente_url: lugar.fuente_url,
          activo: !lugar.activo,
        },
      });
      setLugares((actual) => actual.map((l) => (l.id === lugar.id ? actualizado : l)));
    } catch (err) {
      setError(err.message);
    } finally {
      setOcupado(null);
    }
  }

  async function eliminar(lugar) {
    const seguro = window.confirm(
      `¿Eliminar "${lugar.nombre}" del catálogo turístico? Esta acción no se puede deshacer.`,
    );
    if (!seguro) return;
    setOcupado(lugar.id);
    setError("");
    try {
      await api(`/lugares/${lugar.id}`, { method: "DELETE" });
      setLugares((actual) => actual.filter((l) => l.id !== lugar.id));
    } catch (err) {
      setError(err.message);
    } finally {
      setOcupado(null);
    }
  }

  if (cargando) {
    return (
      <section className="seccion">
        <div className="cargando-pagina">Cargando lugares turísticos…</div>
      </section>
    );
  }

  const activos = lugares.filter((l) => l.activo).length;

  return (
    <section className="seccion">
      <nav className="migas" aria-label="Ruta">
        <Link to="/panel">Panel</Link>
        <span>/</span>
        <span>Lugares turísticos</span>
      </nav>

      <div className="pagina-cabecera">
        <div>
          <span className="sobretitulo">Promoción turística</span>
          <h1>Lugares turísticos</h1>
          <p>
            Atractivos de Santander que se muestran a los visitantes en la app. Cada lugar debe
            tener una fuente citada (Wikipedia u OpenStreetMap) y coordenadas verificables.
          </p>
        </div>
        <div className="acciones-cabecera">
          <Link className="boton boton-fantasma" to="/panel">
            Volver al panel
          </Link>
          <Link className="boton boton-primario" to="/panel/lugares/nuevo">
            + Nuevo lugar
          </Link>
        </div>
      </div>

      {error && <div className="alerta alerta-error">{error}</div>}

      <div className="metricas">
        <div className="metrica">
          <span>Lugares registrados</span>
          <strong>{lugares.length}</strong>
          <small>en el catálogo turístico</small>
        </div>
        <div className="metrica">
          <span>Visibles en la app</span>
          <strong>{activos}</strong>
          <small>activos para los visitantes</small>
        </div>
      </div>

      <div className="tabla-envoltura">
        <table className="tabla">
          <thead>
            <tr>
              <th>Lugar</th>
              <th>Temática</th>
              <th>Coordenadas</th>
              <th>Fuente</th>
              <th>Estado</th>
              <th aria-label="Acciones" />
            </tr>
          </thead>
          <tbody>
            {lugares.length === 0 && (
              <tr>
                <td colSpan={6}>
                  <div className="estado-vacio compacto">
                    <p>Aún no hay lugares registrados.</p>
                    <Link className="boton boton-primario" to="/panel/lugares/nuevo">
                      Registrar el primero
                    </Link>
                  </div>
                </td>
              </tr>
            )}
            {lugares.map((lugar) => (
              <tr key={lugar.id}>
                <td>
                  <strong>{lugar.nombre}</strong>
                  <small>{lugar.municipio}</small>
                </td>
                <td>{nombreTematica(lugar.tematica)}</td>
                <td>
                  {Number(lugar.lat).toFixed(4)}, {Number(lugar.lng).toFixed(4)}
                </td>
                <td>
                  <a className="enlace-accion" href={lugar.fuente_url} target="_blank" rel="noreferrer">
                    {lugar.fuente}
                  </a>
                </td>
                <td>
                  <span className={`sello ${lugar.activo ? "sello-verde" : "sello-gris"}`}>
                    {lugar.activo ? "activo" : "inactivo"}
                  </span>
                </td>
                <td>
                  <div className="acciones-tabla">
                    <Link className="enlace-accion" to={`/panel/lugares/${lugar.id}`}>
                      Editar
                    </Link>
                    <button
                      type="button"
                      className="enlace-accion"
                      onClick={() => alternarActivo(lugar)}
                      disabled={ocupado === lugar.id}
                    >
                      {lugar.activo ? "Desactivar" : "Activar"}
                    </button>
                    <button
                      type="button"
                      className="enlace-accion peligro"
                      onClick={() => eliminar(lugar)}
                      disabled={ocupado === lugar.id}
                    >
                      {ocupado === lugar.id ? "Procesando…" : "Eliminar"}
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
