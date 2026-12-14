import { Link } from "react-router-dom";

export default function Footer() {
  return (
    <footer className="pie">
      <div className="pie-interna">
        <div className="pie-marca">
          <strong>Vive Santander</strong>
          <p>
            Plataforma para la gestión de eventos turísticos y culturales del departamento. Esta
            versión web es el panel de los organizadores; los visitantes reservan desde la
            aplicación móvil.
          </p>
        </div>
        <div className="pie-columna">
          <h4>Organizadores</h4>
          <Link to="/registro">Crear cuenta</Link>
          <Link to="/ingresar">Ingresar</Link>
          <Link to="/panel">Panel de eventos</Link>
        </div>
        <div className="pie-columna">
          <h4>Plataforma</h4>
          <span>Aplicación móvil para visitantes</span>
          <span>Servidor y base de datos compartidos</span>
          <span>Datos de demostración</span>
        </div>
        <div className="pie-columna">
          <h4>Proyecto</h4>
          <span>Tecnología en Desarrollo de Sistemas Informáticos — UTS</span>
          <span>Trabajo de grado 65-2026-160</span>
        </div>
      </div>
      <div className="pie-base">
        <span>Prototipo académico · 2026</span>
        <span>Vive Santander</span>
      </div>
    </footer>
  );
}
