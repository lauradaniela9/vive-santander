export const TEMATICAS = [
  { slug: "naturaleza", nombre: "Naturaleza" },
  { slug: "patrimonio", nombre: "Patrimonio" },
  { slug: "aventura", nombre: "Aventura" },
  { slug: "mirador", nombre: "Mirador" },
];

export function nombreTematica(slug) {
  return TEMATICAS.find((t) => t.slug === slug)?.nombre || slug;
}
