-- Esquema de la plataforma Vive Santander
-- PostgreSQL 18 + PostGIS. Base: santander_eventos

CREATE EXTENSION IF NOT EXISTS postgis;

DROP TABLE IF EXISTS lugares_turisticos CASCADE;
DROP TABLE IF EXISTS favoritos CASCADE;
DROP TABLE IF EXISTS reservas CASCADE;
DROP TABLE IF EXISTS eventos CASCADE;
DROP TABLE IF EXISTS categorias CASCADE;
DROP TABLE IF EXISTS usuarios CASCADE;

CREATE TABLE usuarios (
    id            serial PRIMARY KEY,
    nombre        text NOT NULL,
    email         text NOT NULL,
    password_hash text,
    rol           text NOT NULL CHECK (rol IN ('visitante', 'organizador')),
    municipio     text,
    preferencias  text[] NOT NULL DEFAULT '{}',
    acepta_privacidad    boolean NOT NULL DEFAULT false,
    acepta_privacidad_en timestamptz,
    mayor_edad           boolean NOT NULL DEFAULT false,
    creado_en     timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX usuarios_email_uq ON usuarios (lower(email));

CREATE TABLE categorias (
    id     serial PRIMARY KEY,
    slug   text NOT NULL UNIQUE,
    nombre text NOT NULL,
    color  text NOT NULL DEFAULT '#2E74B5'
);

CREATE TABLE eventos (
    id             serial PRIMARY KEY,
    organizador_id int NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    titulo         text NOT NULL,
    descripcion    text NOT NULL,
    categoria_id   int NOT NULL REFERENCES categorias (id),
    municipio      text NOT NULL,
    lugar          text NOT NULL,
    direccion      text,
    lat            double precision NOT NULL CHECK (lat BETWEEN -90 AND 90),
    lng            double precision NOT NULL CHECK (lng BETWEEN -180 AND 180),
    geog           geography(Point, 4326) GENERATED ALWAYS AS
                   (st_setsrid(st_makepoint(lng, lat), 4326)::geography) STORED,
    inicio         timestamptz NOT NULL,
    fin            timestamptz,
    aforo          int NOT NULL CHECK (aforo > 0),
    precio         numeric(10, 2) NOT NULL DEFAULT 0 CHECK (precio >= 0),
    imagen_url     text,
    estado         text NOT NULL DEFAULT 'publicado'
                   CHECK (estado IN ('borrador', 'publicado', 'cancelado')),
    creado_en      timestamptz NOT NULL DEFAULT now(),
    CHECK (fin IS NULL OR fin >= inicio)
);
CREATE INDEX eventos_geog_idx ON eventos USING gist (geog);
CREATE INDEX eventos_inicio_idx ON eventos (inicio);
CREATE INDEX eventos_categoria_idx ON eventos (categoria_id);

CREATE TABLE reservas (
    id           serial PRIMARY KEY,
    evento_id    int NOT NULL REFERENCES eventos (id) ON DELETE CASCADE,
    usuario_id   int NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    cantidad     int NOT NULL CHECK (cantidad BETWEEN 1 AND 10),
    estado       text NOT NULL DEFAULT 'confirmada'
                 CHECK (estado IN ('confirmada', 'cancelada')),
    codigo       text NOT NULL UNIQUE,
    creado_en    timestamptz NOT NULL DEFAULT now(),
    cancelada_en timestamptz
);
CREATE UNIQUE INDEX reservas_una_activa_uq
    ON reservas (evento_id, usuario_id) WHERE estado = 'confirmada';
CREATE INDEX reservas_evento_idx ON reservas (evento_id) WHERE estado = 'confirmada';
CREATE INDEX reservas_usuario_idx ON reservas (usuario_id);

CREATE TABLE favoritos (
    usuario_id int NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    evento_id  int NOT NULL REFERENCES eventos (id) ON DELETE CASCADE,
    creado_en  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (usuario_id, evento_id)
);
CREATE INDEX favoritos_evento_idx ON favoritos (evento_id);

-- Promoción turística: atractivos de Santander con ubicación y fuente citada.
CREATE TABLE lugares_turisticos (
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
    direccion   text,
    fuente      text NOT NULL,
    fuente_url  text NOT NULL,
    activo      boolean NOT NULL DEFAULT true,
    creado_en   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX lugares_geog_idx ON lugares_turisticos USING gist (geog);
CREATE UNIQUE INDEX lugares_nombre_municipio_uq
    ON lugares_turisticos (lower(nombre), lower(municipio));
