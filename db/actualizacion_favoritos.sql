-- Actualización para bases ya creadas (local o Supabase)
-- Agrega la lista de eventos guardados (favoritos) del visitante

CREATE TABLE IF NOT EXISTS favoritos (
    usuario_id int NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    evento_id  int NOT NULL REFERENCES eventos (id) ON DELETE CASCADE,
    creado_en  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (usuario_id, evento_id)
);
CREATE INDEX IF NOT EXISTS favoritos_evento_idx ON favoritos (evento_id);
