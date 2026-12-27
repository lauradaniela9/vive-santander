import { useEffect } from "react";
import { Link, Navigate, Route, Routes, useLocation } from "react-router-dom";
import { useAuth } from "./auth.jsx";
import Header from "./components/Header.jsx";
import Footer from "./components/Footer.jsx";
import Inicio from "./pages/Inicio.jsx";
import Ingresar from "./pages/Ingresar.jsx";
import Registro from "./pages/Registro.jsx";
import Panel from "./pages/Panel.jsx";
import EventoForm from "./pages/EventoForm.jsx";
import Asistentes from "./pages/Asistentes.jsx";
import Lugares from "./pages/Lugares.jsx";
import LugarForm from "./pages/LugarForm.jsx";

function ScrollArriba() {
  const { pathname } = useLocation();
  useEffect(() => {
    window.scrollTo({ top: 0, behavior: "instant" });
  }, [pathname]);
  return null;
}

function RutaPrivada({ children }) {
  const { usuario, cargando } = useAuth();
  const location = useLocation();

  if (cargando) return <div className="cargando-pagina">Cargando tu sesión…</div>;
  if (!usuario) {
    return (
      <Navigate
        to={`/ingresar?volver=${encodeURIComponent(location.pathname + location.search)}`}
        replace
      />
    );
  }
  if (usuario.rol !== "organizador") return <Navigate to="/" replace />;
  return children;
}

function NoEncontrada() {
  return (
    <section className="seccion">
      <div className="estado-vacio">
        <h1>Esta página no existe</h1>
        <p>Puede que el enlace haya cambiado. Vuelve al inicio del panel para continuar.</p>
        <Link className="boton boton-primario" to="/">
          Volver al inicio
        </Link>
      </div>
    </section>
  );
}

export default function App() {
  return (
    <>
      <ScrollArriba />
      <Header />
      <main className="contenido">
        <Routes>
          <Route path="/" element={<Inicio />} />
          <Route path="/ingresar" element={<Ingresar />} />
          <Route path="/registro" element={<Registro />} />
          <Route
            path="/panel"
            element={
              <RutaPrivada>
                <Panel />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/nuevo"
            element={
              <RutaPrivada>
                <EventoForm />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/evento/:id"
            element={
              <RutaPrivada>
                <EventoForm />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/evento/:id/asistentes"
            element={
              <RutaPrivada>
                <Asistentes />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/lugares"
            element={
              <RutaPrivada>
                <Lugares />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/lugares/nuevo"
            element={
              <RutaPrivada>
                <LugarForm />
              </RutaPrivada>
            }
          />
          <Route
            path="/panel/lugares/:id"
            element={
              <RutaPrivada>
                <LugarForm />
              </RutaPrivada>
            }
          />
          <Route path="*" element={<NoEncontrada />} />
        </Routes>
      </main>
      <Footer />
    </>
  );
}
