import "dotenv/config";
import bcrypt from "bcryptjs";
import { query, closePool, withTransaction } from "../src/db.js";

const CATEGORIAS = [
  ["cultural", "Cultural", "#7C3AED"],
  ["musical", "Musical", "#DB2777"],
  ["gastronomico", "Gastronómico", "#D97706"],
  ["deportivo", "Deportivo", "#059669"],
  ["turistico", "Turístico", "#0284C7"],
  ["artesanal", "Artesanal", "#B45309"],
];

const USUARIOS = [
  ["Organizador Demo", "organizador@vive.test", "organizador", "San Gil", []],
  ["Visitante Demo", "visitante@vive.test", "visitante", "Bucaramanga", ["musical", "cultural"]],
  ["Camila Rangel", "camila@vive.test", "visitante", "Barichara", ["turistico", "artesanal"]],
  ["Andrés Mejía", "andres@vive.test", "visitante", "Floridablanca", ["deportivo", "gastronomico"]],
];

function inicioEn(dias, hora) {
  const fecha = new Date();
  fecha.setDate(fecha.getDate() + dias);
  fecha.setHours(hora, 0, 0, 0);
  return fecha;
}

function finDe(inicio, horas) {
  return new Date(inicio.getTime() + horas * 3600 * 1000);
}

const EVENTOS = [
  {
    titulo: "Festival de Música de Cuerdas",
    descripcion:
      "Tres días de conciertos con agrupaciones de cuerdas de Santander en el parque principal de San Gil. Incluye muestras de lutería y talleres abiertos para estudiantes.",
    categoria: "musical",
    municipio: "San Gil",
    lugar: "Parque Principal La Libertad",
    direccion: "Calle 12 # 9-40",
    lat: 6.5536,
    lng: -73.1345,
    dias: 9,
    hora: 18,
    horas: 5,
    aforo: 300,
    precio: 35000,
  },
  {
    titulo: "Feria Artesanal de Barichara",
    descripcion:
      "Encuentro de talladores, tejedoras y ceramistas del cañón del Chicamocha. Los visitantes pueden recorrer los talleres, comprar piezas y participar en demostraciones en vivo.",
    categoria: "artesanal",
    municipio: "Barichara",
    lugar: "Parque Principal",
    direccion: "Carrera 5 # 5-12",
    lat: 6.6357,
    lng: -73.2228,
    dias: 4,
    hora: 9,
    horas: 8,
    aforo: 200,
    precio: 0,
  },
  {
    titulo: "Noche de Museos",
    descripcion:
      "Recorrido nocturno por seis museos y casas de cultura de Bucaramanga, con visitas guiadas cada media hora y presentaciones de música de cámara.",
    categoria: "cultural",
    municipio: "Bucaramanga",
    lugar: "Casa de la Cultura Custodio García Rovira",
    direccion: "Carrera 12 # 11-54",
    lat: 7.1193,
    lng: -73.1227,
    dias: 2,
    hora: 17,
    horas: 4,
    aforo: 150,
    precio: 15000,
  },
  {
    titulo: "Ruta del Café y la Panela",
    descripcion:
      "Caminata guiada por fincas cafeteras de Curití, con recorrido por el trapiche, degustación de panela y almuerzo campesino. Cupos limitados por grupo de transporte.",
    categoria: "turistico",
    municipio: "Curití",
    lugar: "Parque Principal de Curití",
    direccion: "Calle 4 # 3-20",
    lat: 6.6053,
    lng: -73.0694,
    dias: 7,
    hora: 7,
    horas: 9,
    aforo: 25,
    precio: 80000,
  },
  {
    titulo: "Concierto al Parque",
    descripcion:
      "Concierto gratuito de música popular y carranga para toda la familia. La programación incluye agrupaciones locales y una zona gastronómica con emprendimientos del municipio.",
    categoria: "musical",
    municipio: "Floridablanca",
    lugar: "Parque Principal",
    direccion: "Calle 5 # 7-30",
    lat: 7.0647,
    lng: -73.0864,
    dias: 3,
    hora: 16,
    horas: 5,
    aforo: 500,
    precio: 0,
  },
  {
    titulo: "Festival Gastronómico Sabores de Santander",
    descripcion:
      "Muestra de cocina tradicional santandereana: hormiga culona, cabro, mute y dulces típicos, con clases cortas de cocina y mercado campesino.",
    categoria: "gastronomico",
    municipio: "Bucaramanga",
    lugar: "Centro de Convenciones",
    direccion: "Calle 15 # 23-15",
    lat: 7.1151,
    lng: -73.1238,
    dias: 18,
    hora: 11,
    horas: 8,
    aforo: 250,
    precio: 25000,
  },
  {
    titulo: "Caminata Ecológica Cerro de la Cruz",
    descripcion:
      "Recorrido de dificultad media por el sendero del Cerro de la Cruz, con guía de interpretación ambiental y avistamiento de aves. Se recomienda llevar agua y calzado de montaña.",
    categoria: "deportivo",
    municipio: "Zapatoca",
    lugar: "Parque Principal",
    direccion: "Calle 5 # 6-08",
    lat: 6.8183,
    lng: -73.2678,
    dias: 6,
    hora: 6,
    horas: 5,
    aforo: 40,
    precio: 20000,
  },
  {
    titulo: "Teatro de Calle en Girón",
    descripcion:
      "Jornada de teatro, malabares y música en el centro histórico de Girón. Las obras se presentan en tres plazas y el acceso es libre hasta completar aforo.",
    categoria: "cultural",
    municipio: "Girón",
    lugar: "Parque Principal",
    direccion: "Calle 30 # 27-20",
    lat: 7.0705,
    lng: -73.1698,
    dias: 14,
    hora: 15,
    horas: 5,
    aforo: 180,
    precio: 0,
  },
  {
    titulo: "Feria del Dulce y la Artesanía",
    descripcion:
      "Exposición y venta de dulces tradicionales, tejidos y trabajos en madera de Villanueva, con talleres para niños y muestra de la cocina de horno de barro.",
    categoria: "gastronomico",
    municipio: "Villanueva",
    lugar: "Coliseo Municipal",
    direccion: "Carrera 15 # 13-27",
    lat: 6.6719,
    lng: -73.1742,
    dias: 24,
    hora: 10,
    horas: 8,
    aforo: 220,
    precio: 0,
  },
  {
    titulo: "Avistamiento de Aves en Piedecuesta",
    descripcion:
      "Salida de campo con guías locales para observar aves endémicas del bosque seco. Incluye transporte desde el parque principal, binoculares y desayuno.",
    categoria: "turistico",
    municipio: "Piedecuesta",
    lugar: "Parque Principal",
    direccion: "Calle 6 # 8-25",
    lat: 6.9879,
    lng: -73.0495,
    dias: 30,
    hora: 5,
    horas: 6,
    aforo: 20,
    precio: 45000,
  },
];

const RESERVAS = [
  ["camila@vive.test", "Festival de Música de Cuerdas", 3, "VS-SEED01"],
  ["andres@vive.test", "Festival de Música de Cuerdas", 2, "VS-SEED02"],
  ["visitante@vive.test", "Ruta del Café y la Panela", 2, "VS-SEED03"],
  ["camila@vive.test", "Noche de Museos", 1, "VS-SEED04"],
];

async function main() {
  const hash = await bcrypt.hash("Demo1234", 10);

  await withTransaction(async (client) => {
    await client.query("TRUNCATE favoritos, reservas, eventos, categorias, usuarios RESTART IDENTITY CASCADE");

    for (const [slug, nombre, color] of CATEGORIAS) {
      await client.query("INSERT INTO categorias (slug, nombre, color) VALUES ($1, $2, $3)", [
        slug,
        nombre,
        color,
      ]);
    }

    const idsUsuarios = {};
    for (const [nombre, email, rol, municipio, preferencias] of USUARIOS) {
      const { rows } = await client.query(
        `INSERT INTO usuarios (nombre, email, password_hash, rol, municipio, preferencias)
         VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
        [nombre, email, hash, rol, municipio, preferencias],
      );
      idsUsuarios[email] = rows[0].id;
    }

    const organizadorId = idsUsuarios["organizador@vive.test"];
    const idsEventos = {};

    for (const evento of EVENTOS) {
      const inicio = inicioEn(evento.dias, evento.hora);
      const fin = finDe(inicio, evento.horas);
      const { rows } = await client.query(
        `INSERT INTO eventos
           (organizador_id, titulo, descripcion, categoria_id, municipio, lugar, direccion,
            lat, lng, inicio, fin, aforo, precio)
         VALUES ($1, $2, $3, (SELECT id FROM categorias WHERE slug = $4), $5, $6, $7, $8, $9, $10, $11, $12, $13)
         RETURNING id`,
        [
          organizadorId,
          evento.titulo,
          evento.descripcion,
          evento.categoria,
          evento.municipio,
          evento.lugar,
          evento.direccion,
          evento.lat,
          evento.lng,
          inicio,
          fin,
          evento.aforo,
          evento.precio,
        ],
      );
      idsEventos[evento.titulo] = rows[0].id;
    }

    for (const [email, titulo, cantidad, codigo] of RESERVAS) {
      await client.query(
        `INSERT INTO reservas (evento_id, usuario_id, cantidad, codigo)
         VALUES ($1, $2, $3, $4)`,
        [idsEventos[titulo], idsUsuarios[email], cantidad, codigo],
      );
    }
  });

  const conteo = await query(
    `SELECT (SELECT count(*) FROM usuarios)::int AS usuarios,
            (SELECT count(*) FROM eventos)::int AS eventos,
            (SELECT count(*) FROM reservas)::int AS reservas`,
  );
  console.log("Datos demo cargados:", conteo.rows[0]);
  console.log("Organizador: organizador@vive.test / Demo1234");
  console.log("Visitante:   visitante@vive.test / Demo1234");
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(() => closePool());
