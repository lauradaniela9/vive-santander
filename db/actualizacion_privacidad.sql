-- Actualización para bases ya creadas (local o Supabase)
-- Agrega el registro del aviso de privacidad y la verificación de mayoría de edad (HU-08)

ALTER TABLE usuarios
    ADD COLUMN IF NOT EXISTS acepta_privacidad boolean NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS acepta_privacidad_en timestamptz,
    ADD COLUMN IF NOT EXISTS mayor_edad boolean NOT NULL DEFAULT false;
