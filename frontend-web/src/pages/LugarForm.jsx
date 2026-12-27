import { useEffect, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { api } from "../api.js";
import { MUNICIPIOS, buscarMunicipio } from "../municipios.js";
import { TEMATICAS } from "../tematicas.js";

const VACIO = {
  nombre: "",
  descripcion: "",
  tematica: "naturaleza",
  municipio: "",
  lat: "",
  lng: "",
  fuente: "",
  fuente_url: "",
  estado: "activo",
};

export default function LugarForm() {
  const { id } = useParams();
  const navegar = useNavigate();
  const editando = Boolean(id);
  const [form, setForm] = useState(VACIO);
  const [cargando, setCargando] = useState(editando);
  const [enviando, setEnviando] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    if (!editando) return;
    api(`/lugares/${id}`)
      .then(({ lugar }) => {
        setForm({
          nombre: lugar.nombre,
          descripcion: lugar.descripcion,
          tematica: lugar.tematica,
          municipio: lugar.municipio,
          lat: String(lugar.lat),
          lng: String(lugar.lng),
          fuente: lugar.fuente,
          fuente_url: lugar.fuente_url,
          estado: lugar.activo ? "activo" : "inactivo",
        });
      })
      .catch((err) => setError(err.message))
      .finally(() => setCargando(false));
  }, [id, editando]);

  function cambiar(campo, valor) {
    setForm((actual) => ({ ...actual, [campo]: valor }));
  }

  function usarCoordenadas() {
    const municipio = buscarMunicipio(form.municipio);
    if (!municipio) {
      setError("Escribe un municipio de la lista para ubicarlo en el mapa.");
      return;
    }
    setForm((actual) => ({
      ...actual,
      lat: String(municipio.lat),
      lng: String(municipio.lng),
    }));
    setError("");
  }

  async function enviar(e) {
    e.preventDefault();
    setEnviando(true);
    setError("");
    try {
      const cuerpo = {
        nombre: form.nombre,
        descripcion: form.descripcion,
        tematica: form.tematica,
        municipio: form.municipio,
        lat: Number(form.lat),
        lng: Number(form.lng),
        fuente: form.fuente,
        fuente_url: form.fuente_url,
        activo: form.estado === "activo",
      };
      if (!Number.isFinite(cuerpo.lat) || !Number.isFinite(cuerpo.lng)) {
        throw new Error("Escribe la latitud y la longitud, o usa las coordenadas del municipio.");
      }
      if (editando) {
        await api(`/lugares/${id}`, { method: "PUT", body: cuerpo });
      } else {
        await api("/lugares", { method: "POST", body: cuerpo });
      }
      navegar("/panel/lugares");
    } catch (err) {
      setError(err.message);
    } finally {
      setEnviando(false);
    }
  }

  if (cargando) {
    return (
      <section className="seccion">
        <div className="cargando-pagina">Cargando lugar…</div>
      </section>
    );
  }

  return (
    <section className="seccion">
      <nav className="migas" aria-label="Ruta">
        <Link to="/panel">Panel</Link>
        <span>/</span>
        <Link to="/panel/lugares">Lugares turísticos</Link>
        <span>/</span>
        <span>{editando ? "Editar lugar" : "Nuevo lugar"}</span>
      </nav>

      <div className="pagina-cabecera">
        <div>
          <span className="sobretitulo">
            {editando ? "Actualiza la información" : "Promoción turística"}
          </span>
          <h1>{editando ? "Editar lugar turístico" : "Nuevo lugar turístico"}</h1>
          <p>
            Describe el atractivo, ubícalo en el mapa y cita de dónde salió el dato. Los visitantes
            lo verán en Explorar y en el Mapa de la app.
          </p>
        </div>
        <Link className="boton boton-fantasma" to="/panel/lugares">
          Volver a lugares
        </Link>
      </div>

      <form onSubmit={enviar} className="formulario formulario-evento">
        <div className="form-columna">
          <label>
            Nombre del lugar
            <input
              value={form.nombre}
              onChange={(e) => cambiar("nombre", e.target.value)}
              placeholder="Parque Natural El Gallineral"
              required
              minLength={3}
              maxLength={140}
            />
          </label>

          <label>
            Descripción
            <textarea
              rows={5}
              value={form.descripcion}
              onChange={(e) => cambiar("descripcion", e.target.value)}
              placeholder="Qué lo hace especial, qué se puede hacer allí y qué debe saber el visitante…"
              required
              minLength={20}
            />
          </label>

          <div className="form-fila">
            <label>
              Temática
              <select
                value={form.tematica}
                onChange={(e) => cambiar("tematica", e.target.value)}
                required
              >
                {TEMATICAS.map((t) => (
                  <option key={t.slug} value={t.slug}>
                    {t.nombre}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Visibilidad
              <select value={form.estado} onChange={(e) => cambiar("estado", e.target.value)}>
                <option value="activo">Activo (visible en la app)</option>
                <option value="inactivo">Inactivo (oculto)</option>
              </select>
            </label>
          </div>

          <label>
            Municipio
            <input
              value={form.municipio}
              onChange={(e) => cambiar("municipio", e.target.value)}
              placeholder="San Gil"
              list="municipios-lugar"
              required
            />
            <datalist id="municipios-lugar">
              {MUNICIPIOS.map((m) => (
                <option key={m.nombre} value={m.nombre} />
              ))}
            </datalist>
          </label>

          <div className="form-fila coordenadas">
            <label>
              Latitud
              <input
                type="number"
                step="any"
                value={form.lat}
                onChange={(e) => cambiar("lat", e.target.value)}
                placeholder="6.5499"
                required
              />
            </label>
            <label>
              Longitud
              <input
                type="number"
                step="any"
                value={form.lng}
                onChange={(e) => cambiar("lng", e.target.value)}
                placeholder="-73.1282"
                required
              />
            </label>
            <button type="button" className="boton boton-fantasma" onClick={usarCoordenadas}>
              Usar coordenadas del municipio
            </button>
          </div>

          <div className="form-fila">
            <label>
              Fuente del dato
              <input
                value={form.fuente}
                onChange={(e) => cambiar("fuente", e.target.value)}
                placeholder="Wikipedia u OpenStreetMap"
                required
                minLength={3}
                maxLength={160}
              />
            </label>
            <label>
              URL de la fuente
              <input
                type="url"
                value={form.fuente_url}
                onChange={(e) => cambiar("fuente_url", e.target.value)}
                placeholder="https://es.wikipedia.org/wiki/…"
                required
                maxLength={500}
              />
            </label>
          </div>

          {error && <div className="alerta alerta-error">{error}</div>}

          <div className="form-acciones">
            <button type="submit" className="boton boton-primario boton-grande" disabled={enviando}>
              {enviando ? "Guardando…" : editando ? "Guardar cambios" : "Registrar lugar"}
            </button>
            <Link className="boton boton-fantasma" to="/panel/lugares">
              Cancelar
            </Link>
          </div>
        </div>

        <aside className="form-ayuda">
          <h3>Buenas prácticas</h3>
          <ul>
            <li>Usa el nombre oficial del atractivo y no lo repitas en el mismo municipio.</li>
            <li>
              Explica en pocas frases qué es, qué se puede hacer y cualquier recomendación práctica
              para la visita.
            </li>
            <li>
              Cita siempre la fuente (Wikipedia, OpenStreetMap u otra pública) y pega su enlace
              directo.
            </li>
            <li>
              Las coordenadas ubican el pin en el mapa; puedes partir de las del municipio y
              ajustarlas.
            </li>
            <li>
              Si un lugar deja de estar disponible, desactívalo en vez de eliminarlo: dejará de
              mostrarse en la app sin perder el registro.
            </li>
          </ul>
          <div className="nota-destacada">
            <strong>Temáticas</strong>
            <p>
              Naturaleza (ríos, cascadas, páramos), Patrimonio (centros históricos, museos),
              Aventura (deportes y experiencias) y Mirador (vistas y ceremonias).
            </p>
          </div>
        </aside>
      </form>
    </section>
  );
}
