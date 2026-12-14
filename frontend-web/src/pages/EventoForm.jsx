import { useEffect, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { api } from "../api.js";
import { MUNICIPIOS, buscarMunicipio } from "../municipios.js";
import { paraInput } from "../format.js";

const VACIO = {
  titulo: "",
  descripcion: "",
  categoria: "",
  municipio: "",
  lugar: "",
  direccion: "",
  lat: "",
  lng: "",
  inicio: "",
  fin: "",
  aforo: "",
  precio: "0",
  estado: "publicado",
};

export default function EventoForm() {
  const { id } = useParams();
  const navegar = useNavigate();
  const editando = Boolean(id);
  const [form, setForm] = useState(VACIO);
  const [categorias, setCategorias] = useState([]);
  const [cargando, setCargando] = useState(editando);
  const [enviando, setEnviando] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    api("/categorias")
      .then((datos) => {
        setCategorias(datos.categorias);
        setForm((actual) => ({
          ...actual,
          categoria: actual.categoria || datos.categorias[0]?.slug || "",
        }));
      })
      .catch(() => setError("No pudimos cargar las categorías."));
  }, []);

  useEffect(() => {
    if (!editando) return;
    api(`/eventos/${id}`)
      .then(({ evento }) => {
        setForm({
          titulo: evento.titulo,
          descripcion: evento.descripcion,
          categoria: evento.categoria,
          municipio: evento.municipio,
          lugar: evento.lugar,
          direccion: evento.direccion || "",
          lat: String(evento.lat),
          lng: String(evento.lng),
          inicio: paraInput(evento.inicio),
          fin: paraInput(evento.fin),
          aforo: String(evento.aforo),
          precio: String(evento.precio),
          estado: evento.estado === "cancelado" ? "publicado" : evento.estado,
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
        titulo: form.titulo,
        descripcion: form.descripcion,
        categoria: form.categoria,
        municipio: form.municipio,
        lugar: form.lugar,
        direccion: form.direccion,
        lat: Number(form.lat),
        lng: Number(form.lng),
        inicio: new Date(form.inicio).toISOString(),
        fin: form.fin ? new Date(form.fin).toISOString() : null,
        aforo: Number(form.aforo),
        precio: Number(form.precio || 0),
        estado: form.estado,
      };
      if (!Number.isFinite(cuerpo.lat) || !Number.isFinite(cuerpo.lng)) {
        throw new Error("Escribe la latitud y la longitud, o usa las coordenadas del municipio.");
      }
      if (editando) {
        await api(`/eventos/${id}`, { method: "PUT", body: cuerpo });
      } else {
        await api("/eventos", { method: "POST", body: cuerpo });
      }
      navegar("/panel");
    } catch (err) {
      setError(err.message);
    } finally {
      setEnviando(false);
    }
  }

  if (cargando) {
    return (
      <section className="seccion">
        <div className="cargando-pagina">Cargando evento…</div>
      </section>
    );
  }

  return (
    <section className="seccion">
      <nav className="migas" aria-label="Ruta">
        <Link to="/panel">Panel</Link>
        <span>/</span>
        <span>{editando ? "Editar evento" : "Nuevo evento"}</span>
      </nav>

      <div className="pagina-cabecera">
        <div>
          <span className="sobretitulo">{editando ? "Actualiza la información" : "Publica tu plan"}</span>
          <h1>{editando ? "Editar evento" : "Nuevo evento"}</h1>
          <p>Completa los datos. Mientras más claro el lugar y la hora, mejores reservas.</p>
        </div>
        <Link className="boton boton-fantasma" to="/panel">
          Volver al panel
        </Link>
      </div>

      <form onSubmit={enviar} className="formulario formulario-evento">
        <div className="form-columna">
          <label>
            Título del evento
            <input
              value={form.titulo}
              onChange={(e) => cambiar("titulo", e.target.value)}
              placeholder="Festival de música de cuerdas"
              required
              minLength={5}
              maxLength={140}
            />
          </label>

          <label>
            Descripción
            <textarea
              rows={6}
              value={form.descripcion}
              onChange={(e) => cambiar("descripcion", e.target.value)}
              placeholder="Qué harán, para quién es, qué deben llevar…"
              required
              minLength={20}
            />
          </label>

          <div className="form-fila">
            <label>
              Categoría
              <select
                value={form.categoria}
                onChange={(e) => cambiar("categoria", e.target.value)}
                required
              >
                {categorias.map((cat) => (
                  <option key={cat.slug} value={cat.slug}>
                    {cat.nombre}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Estado
              <select value={form.estado} onChange={(e) => cambiar("estado", e.target.value)}>
                <option value="publicado">Publicado</option>
                <option value="borrador">Borrador</option>
              </select>
            </label>
          </div>

          <div className="form-fila">
            <label>
              Municipio
              <input
                value={form.municipio}
                onChange={(e) => cambiar("municipio", e.target.value)}
                placeholder="San Gil"
                list="municipios-evento"
                required
              />
              <datalist id="municipios-evento">
                {MUNICIPIOS.map((m) => (
                  <option key={m.nombre} value={m.nombre} />
                ))}
              </datalist>
            </label>
            <label>
              Lugar
              <input
                value={form.lugar}
                onChange={(e) => cambiar("lugar", e.target.value)}
                placeholder="Parque Principal"
                required
              />
            </label>
          </div>

          <label>
            Dirección
            <input
              value={form.direccion}
              onChange={(e) => cambiar("direccion", e.target.value)}
              placeholder="Calle 12 # 9-40"
            />
          </label>

          <div className="form-fila coordenadas">
            <label>
              Latitud
              <input
                type="number"
                step="any"
                value={form.lat}
                onChange={(e) => cambiar("lat", e.target.value)}
                placeholder="6.5536"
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
                placeholder="-73.1345"
                required
              />
            </label>
            <button type="button" className="boton boton-fantasma" onClick={usarCoordenadas}>
              Usar coordenadas del municipio
            </button>
          </div>

          <div className="form-fila">
            <label>
              Inicio
              <input
                type="datetime-local"
                value={form.inicio}
                onChange={(e) => cambiar("inicio", e.target.value)}
                required
              />
            </label>
            <label>
              Fin (opcional)
              <input
                type="datetime-local"
                value={form.fin}
                onChange={(e) => cambiar("fin", e.target.value)}
              />
            </label>
          </div>

          <div className="form-fila">
            <label>
              Aforo (cupos)
              <input
                type="number"
                min="1"
                value={form.aforo}
                onChange={(e) => cambiar("aforo", e.target.value)}
                placeholder="150"
                required
              />
            </label>
            <label>
              Precio por persona (COP)
              <input
                type="number"
                min="0"
                step="1000"
                value={form.precio}
                onChange={(e) => cambiar("precio", e.target.value)}
              />
            </label>
          </div>

          {error && <div className="alerta alerta-error">{error}</div>}

          <div className="form-acciones">
            <button type="submit" className="boton boton-primario boton-grande" disabled={enviando}>
              {enviando ? "Guardando…" : editando ? "Guardar cambios" : "Publicar evento"}
            </button>
            <Link className="boton boton-fantasma" to="/panel">
              Cancelar
            </Link>
          </div>
        </div>

        <aside className="form-ayuda">
          <h3>Buenas prácticas</h3>
          <ul>
            <li>Usa un título corto y distinto; evita «Festival» sin apellido.</li>
            <li>Explica el plan en 3 o 4 frases: qué, dónde, para quién y qué llevar.</li>
            <li>Revisa la hora real de inicio: es la que verá el visitante.</li>
            <li>
              El aforo controla las reservas automáticamente; si lo reduces por debajo de lo ya
              reservado, el sistema bloqueará nuevas reservas.
            </li>
            <li>Las coordenadas ubican el punto en el mapa; puedes usar las del municipio y ajustar.</li>
          </ul>
          <div className="nota-destacada">
            <strong>Consejo</strong>
            <p>
              Publica con al menos una semana de anticipación: los eventos con fecha cercana
              aparecen mejor rankeados en las recomendaciones.
            </p>
          </div>
        </aside>
      </form>
    </section>
  );
}
