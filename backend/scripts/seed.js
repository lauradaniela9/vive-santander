import "dotenv/config";
import bcrypt from "bcryptjs";
import { query, closePool, withTransaction } from "../src/db.js";
import { EVENTOS_SANTANDER, LUGARES_SANTANDER } from "./catalogo_santander.js";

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

const EVENTOS_DEMO = [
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

// Sitios reales de Santander con fuente pública citada (Wikipedia / OpenStreetMap).
const LUGARES_BASE = [
  ["Centro hist?rico de Barichara", "Pueblo Patrimonio de Colombia, reconocido por sus calles empedradas y su arquitectura colonial de finales del siglo XVIII; su centro hist?rico fue declarado Monumento Nacional en 1978.", "Barichara", "patrimonio", 6.63611111, -73.22361111, "Wikipedia", "https://es.wikipedia.org/wiki/Barichara", "https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280", "Carrera 5 con Calle 4, Centro hist?rico, Barichara, Santander"],
  ["Guane", "Antiguo poblado de los ind?genas guane, a unos 9 km de Barichara; conserva su iglesia, su museo arqueol?gico y el final del Camino Real.", "Barichara", "patrimonio", 6.6780447, -73.2400772, "OpenStreetMap", "https://www.openstreetmap.org/way/422468097", "https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280", "Calle Real, Corregimiento de Guane, Barichara, Santander"],
  ["Parque Nacional del Chicamocha (Panachi)", "Parque tem?tico junto al ca??n del Chicamocha, con telef?rico, miradores y actividades de aventura como parapente y canopy.", "Aratoca", "aventura", 6.7906569, -73.0035709, "OpenStreetMap", "https://www.openstreetmap.org/way/1420267104", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "Km 54 v?a Bucaramanga - San Gil (Aratoca), Santander"],
  ["Mesa de los Santos", "Municipio de la provincia Metropolitana y puerta de entrada al ca??n del Chicamocha, con miradores, fincas y deportes de aventura.", "Los Santos", "mirador", 6.75611111, -73.10222222, "Wikipedia", "https://es.wikipedia.org/wiki/Los_Santos_(Santander)", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "V?a Acuaparque - Los Curos, Mesa de Los Santos, Santander"],
  ["Parque Natural El Gallineral", "Parque natural a orillas del r?o Fonce, famoso por sus ?rboles de gallinero cubiertos de musgo y sus senderos rodeados de agua.", "San Gil", "naturaleza", 6.5499052, -73.1281511, "OpenStreetMap", "https://www.openstreetmap.org/way/93336009", "https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280", "Carrera 8 entre calles 17 y 19, San Gil, Santander"],
  ["Cascada de Juan Cur?", "Cascada de unos 70 metros rodeada de bosque, con pozos naturales para ba?arse y senderos; se visita con gu?a o por cuenta propia.", "P?ramo", "naturaleza", 6.3682199, -73.1730103, "OpenStreetMap", "https://www.openstreetmap.org/node/4587765293", "https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280", "Vereda La Palma, carretera San Gil - Charal?, P?ramo, Santander"],
  ["EcoParque Cerro del Sant?simo", "Cerro con el monumento al Sant?simo Sacramento, el telef?rico y miradores con vista al ?rea metropolitana de Bucaramanga.", "Floridablanca", "mirador", 7.0821955, -73.0689426, "OpenStreetMap", "https://www.openstreetmap.org/way/1037184400", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "Vereda Helechales, Floridablanca, Santander"],
  ["Centro hist?rico de Gir?n", "Pueblo Patrimonio de Colombia, conocido por su casco antiguo de calles empedradas, casas blancas de puertas oscuras y techos de teja de arcilla.", "Gir?n", "patrimonio", 7.07305556, -73.16805556, "Wikipedia", "https://es.wikipedia.org/wiki/Gir%C3%B3n_(Colombia)", "https://commons.wikimedia.org/wiki/Special:FilePath/Giron%20-%20panoramio%20(2).jpg?width=1280", "Plaza Principal, Carrera 25, Gir?n, Santander"],
  ["Centro hist?rico del Socorro", "Ciudad hist?rica de la Insurrecci?n de los Comuneros de 1781, con iglesias y casonas coloniales; fundada en 1683.", "El Socorro", "patrimonio", 6.46777778, -73.25972222, "Wikipedia", "https://es.wikipedia.org/wiki/El_Socorro_(Santander)", "https://commons.wikimedia.org/wiki/Special:FilePath/Catedral%20de%20Nuestra%20Se%C3%B1ora%20del%20Socorro.jpg?width=1280", "Parque de la Independencia, Calle 16, Socorro, Santander"],
  ["Zapatoca", "Municipio de la provincia Metropolitana, con calles empedradas, arquitectura colonial y entorno de ca?ones y cuevas para el ecoturismo.", "Zapatoca", "patrimonio", 6.815, -73.26833333, "Wikipedia", "https://es.wikipedia.org/wiki/Zapatoca", "https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280", "Parque Principal, Carrera 9, Zapatoca, Santander"],
  ["Cueva del Nitro", "Sitio de turismo de aventura en Zapatoca, conocido por sus cuevas para espeleolog?a y senderos ecol?gicos.", "Zapatoca", "aventura", 6.8036492, -73.2685406, "OpenStreetMap", "https://www.openstreetmap.org/node/6423172389", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "Vereda Nitro, Zapatoca, Santander"],
  ["P?ramo de Santurb?n", "Ecosistema de p?ramo compartido con Norte de Santander, con frailejones, lagunas y nacimientos de agua.", "Vetas", "naturaleza", 7.2838799, -72.8731334, "OpenStreetMap", "https://www.openstreetmap.org/way/447261949", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "Sector P?ramo de Santurb?n, Vetas, Santander"],
  ["Parque Nacional Natural Serran?a de los Yarigu?es", "Parque nacional natural de cerca de 500.000 hect?reas de bosque h?medo y sabanas en la Cordillera Oriental, h?bitat de gran diversidad de aves y mam?feros.", "Simacota", "naturaleza", 6.55, -73.4333, "Wikipedia", "https://es.wikipedia.org/wiki/Parque_nacional_natural_Serran%C3%ADa_de_los_Yarigu%C3%ADes", "https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280", "Serran?a de los Yarigu?es, Simacota, Santander"],
  ["Ci?naga de San Silvestre", "Espejo de agua y humedal del Magdalena Medio junto a Barrancabermeja, con aves, pescadores y paseos en lancha.", "Barrancabermeja", "naturaleza", 7.0943879, -73.809649, "OpenStreetMap", "https://www.openstreetmap.org/relation/1911712", "https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280", "Ci?naga de San Silvestre, v?a Barrancabermeja - Puerto Wilches, Santander"],
];

const EVENTOS = [...EVENTOS_DEMO, ...EVENTOS_SANTANDER];
const LUGARES = [...LUGARES_BASE, ...LUGARES_SANTANDER];

async function main() {
  const hash = await bcrypt.hash("Demo1234", 10);

  await withTransaction(async (client) => {
    await client.query("TRUNCATE favoritos, reservas, eventos, categorias, usuarios, lugares_turisticos RESTART IDENTITY CASCADE");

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

    for (const [nombre, descripcion, municipio, tematica, lat, lng, fuente, fuenteUrl, imagenUrl, direccion] of LUGARES) {
      await client.query(
        `INSERT INTO lugares_turisticos
           (nombre, descripcion, municipio, tematica, lat, lng, fuente, fuente_url, imagen_url, direccion)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)`,
        [nombre, descripcion, municipio, tematica, lat, lng, fuente, fuenteUrl, imagenUrl || null, direccion || municipio],
      );
    }
  });

  const conteo = await query(
    `SELECT (SELECT count(*) FROM usuarios)::int AS usuarios,
            (SELECT count(*) FROM eventos)::int AS eventos,
            (SELECT count(*) FROM reservas)::int AS reservas,
            (SELECT count(*) FROM lugares_turisticos)::int AS lugares`,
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
