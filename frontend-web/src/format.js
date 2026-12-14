const fechaHora = new Intl.DateTimeFormat("es-CO", {
  weekday: "long",
  day: "numeric",
  month: "long",
  hour: "numeric",
  minute: "2-digit",
});

const diaMes = new Intl.DateTimeFormat("es-CO", { day: "numeric", month: "short" });

const diaSemana = new Intl.DateTimeFormat("es-CO", { weekday: "short" });

const moneda = new Intl.NumberFormat("es-CO", {
  style: "currency",
  currency: "COP",
  maximumFractionDigits: 0,
});

export const fechaLarga = (iso) => {
  if (!iso) return "";
  const texto = fechaHora.format(new Date(iso));
  return texto.charAt(0).toUpperCase() + texto.slice(1);
};

export const fechaCorta = (iso) => (iso ? diaMes.format(new Date(iso)) : "");

export const diaDeSemana = (iso) =>
  iso ? diaSemana.format(new Date(iso)).replace(".", "").toUpperCase() : "";

export const hora = (iso) =>
  iso
    ? new Intl.DateTimeFormat("es-CO", { hour: "numeric", minute: "2-digit" }).format(new Date(iso))
    : "";

export const precio = (valor) => (Number(valor) === 0 ? "Gratis" : moneda.format(Number(valor)));

export const distanciaTexto = (km) => {
  if (km == null) return null;
  if (km < 1) return "a menos de 1 km";
  return `a ${Number(km).toFixed(1)} km`;
};

export const paraInput = (iso) => {
  if (!iso) return "";
  const fecha = new Date(iso);
  const local = new Date(fecha.getTime() - fecha.getTimezoneOffset() * 60000);
  return local.toISOString().slice(0, 16);
};

export const porcentajeOcupado = (evento) => {
  if (!evento?.aforo) return 0;
  return Math.min(100, Math.round((evento.reservados / evento.aforo) * 100));
};
