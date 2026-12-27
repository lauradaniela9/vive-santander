-- Actualización: módulo de promoción turística (lugares turísticos de Santander)
-- Se puede ejecutar varias veces sin perder datos existentes.
-- Los sitios y coordenadas provienen de fuentes públicas citadas (Wikipedia y OpenStreetMap).

CREATE TABLE IF NOT EXISTS lugares_turisticos (
    id          serial PRIMARY KEY,
    nombre      text NOT NULL,
    descripcion text NOT NULL DEFAULT '',
    municipio   text NOT NULL,
    tematica    text NOT NULL DEFAULT 'naturaleza'
                CHECK (tematica IN ('naturaleza', 'patrimonio', 'aventura', 'mirador')),
    lat         double precision NOT NULL CHECK (lat BETWEEN -90 AND 90),
    lng         double precision NOT NULL CHECK (lng BETWEEN -180 AND 180),
    geog        geography(Point, 4326) GENERATED ALWAYS AS
                (st_setsrid(st_makepoint(lng, lat), 4326)::geography) STORED,
    imagen_url  text,
    fuente      text NOT NULL,
    fuente_url  text NOT NULL,
    activo      boolean NOT NULL DEFAULT true,
    creado_en   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS lugares_geog_idx ON lugares_turisticos USING gist (geog);
CREATE UNIQUE INDEX IF NOT EXISTS lugares_nombre_municipio_uq
    ON lugares_turisticos (lower(nombre), lower(municipio));

INSERT INTO lugares_turisticos (nombre, descripcion, municipio, tematica, lat, lng, fuente, fuente_url) VALUES
('Centro histórico de Barichara', 'Pueblo Patrimonio de Colombia, reconocido por sus calles empedradas y su arquitectura colonial de finales del siglo XVIII; su centro histórico fue declarado Monumento Nacional en 1978.', 'Barichara', 'patrimonio', 6.63611111, -73.22361111, 'Wikipedia', 'https://es.wikipedia.org/wiki/Barichara'),
('Guane', 'Antiguo poblado de los indígenas guane, a unos 9 km de Barichara; conserva su iglesia, su museo arqueológico y el final del Camino Real.', 'Barichara', 'patrimonio', 6.6780447, -73.2400772, 'OpenStreetMap', 'https://www.openstreetmap.org/way/422468097'),
('Parque Nacional del Chicamocha (Panachi)', 'Parque temático junto al cañón del Chicamocha, con teleférico, miradores y actividades de aventura como parapente y canopy.', 'Aratoca', 'aventura', 6.7906569, -73.0035709, 'OpenStreetMap', 'https://www.openstreetmap.org/way/1420267104'),
('Mesa de los Santos', 'Municipio de la provincia Metropolitana y puerta de entrada al cañón del Chicamocha, con miradores, fincas y deportes de aventura.', 'Los Santos', 'mirador', 6.75611111, -73.10222222, 'Wikipedia', 'https://es.wikipedia.org/wiki/Los_Santos_(Santander)'),
('Parque Natural El Gallineral', 'Parque natural a orillas del río Fonce, famoso por sus árboles de gallinero cubiertos de musgo y sus senderos rodeados de agua.', 'San Gil', 'naturaleza', 6.5499052, -73.1281511, 'OpenStreetMap', 'https://www.openstreetmap.org/way/93336009'),
('Cascada de Juan Curí', 'Cascada de unos 70 metros rodeada de bosque, con pozos naturales para bañarse y senderos; se visita con guía o por cuenta propia.', 'Páramo', 'naturaleza', 6.3682199, -73.1730103, 'OpenStreetMap', 'https://www.openstreetmap.org/node/4587765293'),
('EcoParque Cerro del Santísimo', 'Cerro con el monumento al Santísimo Sacramento, el teleférico y miradores con vista al área metropolitana de Bucaramanga.', 'Floridablanca', 'mirador', 7.0821955, -73.0689426, 'OpenStreetMap', 'https://www.openstreetmap.org/way/1037184400'),
('Centro histórico de Girón', 'Pueblo Patrimonio de Colombia, conocido por su casco antiguo de calles empedradas, casas blancas de puertas oscuras y techos de teja de arcilla.', 'Girón', 'patrimonio', 7.07305556, -73.16805556, 'Wikipedia', 'https://es.wikipedia.org/wiki/Gir%C3%B3n_(Colombia)'),
('Centro histórico del Socorro', 'Ciudad histórica de la Insurrección de los Comuneros de 1781, con iglesias y casonas coloniales; fundada en 1683.', 'El Socorro', 'patrimonio', 6.46777778, -73.25972222, 'Wikipedia', 'https://es.wikipedia.org/wiki/El_Socorro_(Santander)'),
('Zapatoca', 'Municipio de la provincia Metropolitana, con calles empedradas, arquitectura colonial y entorno de cañones y cuevas para el ecoturismo.', 'Zapatoca', 'patrimonio', 6.815, -73.26833333, 'Wikipedia', 'https://es.wikipedia.org/wiki/Zapatoca'),
('Cueva del Nitro', 'Sitio de turismo de aventura en Zapatoca, conocido por sus cuevas para espeleología y senderos ecológicos.', 'Zapatoca', 'aventura', 6.8036492, -73.2685406, 'OpenStreetMap', 'https://www.openstreetmap.org/node/6423172389'),
('Páramo de Santurbán', 'Ecosistema de páramo compartido con Norte de Santander, con frailejones, lagunas y nacimientos de agua.', 'Vetas', 'naturaleza', 7.2838799, -72.8731334, 'OpenStreetMap', 'https://www.openstreetmap.org/way/447261949'),
('Parque Nacional Natural Serranía de los Yariguíes', 'Parque nacional natural de cerca de 500.000 hectáreas de bosque húmedo y sabanas en la Cordillera Oriental, hábitat de gran diversidad de aves y mamíferos.', 'Simacota', 'naturaleza', 6.55, -73.4333, 'Wikipedia', 'https://es.wikipedia.org/wiki/Parque_nacional_natural_Serran%C3%ADa_de_los_Yarigu%C3%ADes'),
('Ciénaga de San Silvestre', 'Espejo de agua y humedal del Magdalena Medio junto a Barrancabermeja, con aves, pescadores y paseos en lancha.', 'Barrancabermeja', 'naturaleza', 7.0943879, -73.809649, 'OpenStreetMap', 'https://www.openstreetmap.org/relation/1911712')
ON CONFLICT (lower(nombre), lower(municipio)) DO NOTHING;
