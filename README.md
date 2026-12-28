# Vive Santander

Plataforma para la gestión de eventos y la promoción turística de Santander. La plataforma es el sistema completo: la API REST, la base de datos PostgreSQL con PostGIS y las dos interfaces. Trabajo de grado 65-2026-160, Tecnología en Desarrollo de Sistemas Informáticos — UTS.

## Alcance de las interfaces

La propuesta aprobada separa los dos tipos de usuario en dos prototipos:

| Interfaz | Usuario | Qué hace | Tecnología | Carpeta |
| --- | --- | --- | --- | --- |
| Versión web (panel del organizador) | Organizador | Registrarse, iniciar sesión, crear, editar y deshabilitar sus eventos, ver las reservas que recibe y sus asistentes, y administrar el catálogo de lugares turísticos (registrar, editar, activar/desactivar y eliminar) | React 18 + Vite | `frontend-web` |
| Aplicación móvil | Visitante | Registrarse, iniciar sesión, ver eventos en lista, mapa o calendario mensual, filtrarlos (categoría, municipio, radio, orden por fecha, precio o cercanía), recibir recomendaciones, guardar eventos favoritos, reservar y cancelar cupos y trazar la ruta hasta un evento o un lugar turístico desde su ubicación real o una dirección escrita, con navegación en vivo hasta llegar | Flutter | `mobile` |

Ambas interfaces consumen la misma API y la misma base de datos:

```
Panel web (organizador) ─┐
                         ├─► API REST (Node.js) ─► PostgreSQL + PostGIS
App móvil (visitante)  ──┘
```

En el MVP el visitante no usa la versión web y el organizador no usa la aplicación móvil. Cada interfaz rechaza el inicio de sesión del rol que no le corresponde e indica dónde debe entrar.

## Módulos

| Módulo | Interfaz | Qué hace |
| --- | --- | --- |
| Gestión de eventos | Web, `/panel` | Crear, editar, publicar, cancelar eventos y consultar asistentes |
| Geolocalización | Móvil, Mapa, Explorar y Cómo llegar | Mapa OpenStreetMap, calendario mensual con agenda por día, filtros por categoría, municipio y radio de cercanía, orden por fecha, precio o más cercanos, y recorrido por carretera hasta el evento o el lugar turístico (desde el GPS o una dirección escrita) con «Iniciar ruta», seguimiento en vivo, recálculo y aviso de llegada |
| Reservas en línea | Móvil, Detalle y Reservas | Control de aforo transaccional, código único, cancelación |
| Guardados | Móvil, Guardados | El visitante marca eventos con el corazón y los consulta después desde Mi cuenta |
| Recomendaciones | Móvil, Para ti | Puntaje por categoría de interés + distancia + cercanía en el tiempo |
| Promoción turística | Web, `/panel/lugares` · Móvil, Explorar, Mapa y ficha del lugar | Catálogo de 89 lugares turísticos reales de Santander (al menos uno por cada uno de los 87 municipios; naturaleza, patrimonio, aventura y mirador) con coordenadas y fuente citada (OpenStreetMap); el organizador los registra, edita, oculta o elimina y el visitante los explora en carrusel, en el mapa y en su ficha, con «Iniciar ruta» hasta el lugar |

## Estructura

```
plataforma/
├── db/schema.sql          esquema PostgreSQL + PostGIS (usuarios, eventos, reservas, favoritos, lugares turísticos)
├── db/actualizacion_lugares.sql  actualización idempotente: tabla lugares_turisticos + catálogo de lugares reales citados
├── db/actualizacion_eventos.sql  actualización idempotente: eventos demo del catálogo por municipio
├── backend/               API Express 4 + JWT + zod + pg
│   ├── src/routes/        auth, eventos, reservas, recomendaciones, catálogo, favoritos, lugares
│   └── scripts/           seed.js (datos demo) y catalogo_santander.js (87 eventos demo y 75 lugares reales citados)
├── frontend-web/          React 18 + Vite (solo organizadores)
│   └── src/pages/         Inicio, Ingresar, Registro, Panel, EventoForm, Asistentes, Lugares, LugarForm
├── mobile/                Flutter (Android, iOS, web) + flutter_map (solo visitantes)
│   ├── assets/portadas/   ilustraciones de portada por categoría (cultural, musical, …)
│   ├── lib/pantallas/     Explorar, Mapa, Detalle, Lugar, Cómo llegar, ParaTi, Reservas, Guardados, Cuenta
│   ├── lib/rutas.dart     ruta por carretera con OSRM (distancia, duración y mensajes)
│   └── lib/widgets/       tarjetas, pines del mapa, portada del evento, corazón de favoritos, lugar turístico
└── .pgdata/               clúster PostgreSQL local (no versionado)
```

## Puertos

- PostgreSQL: **55433** (clúster propio del proyecto, autenticación `trust` en localhost)
- API: **4000**
- Web (Vite): **5173**, con proxy `/api` hacia la API

## Arranque

```bash
cd plataforma
npm run instalar        # una sola vez
npm run db:start        # inicia el clúster local en 55433
npm run api             # API en http://localhost:4000
npm run web             # panel del organizador en http://localhost:5173
```

Si el clúster no existe todavía:

```bash
"C:/Program Files/PostgreSQL/18/bin/initdb.exe" -D .pgdata -U postgres -A trust -E UTF8
npm run db:start
npm run db:crear
npm run db:esquema
npm run seed
```

`npm run seed` borra y vuelve a cargar los datos demo (6 categorías, 97 eventos —10 base y 87 del catálogo por municipio—, 4 usuarios, 4 reservas y 89 lugares turísticos —14 base y 75 del catálogo por municipio—). No ejecutarlo si ya hay respuestas reales de la investigación.

Si la base ya existía antes del módulo de lugares turísticos, ejecutar `db/actualizacion_lugares.sql` (local con `psql -h localhost -p 55433 -U postgres -d santander_eventos -f db/actualizacion_lugares.sql` o en el SQL Editor de Supabase). El script es idempotente: crea la tabla, sus índices y carga los 89 lugares solo si no existen. Para sumar los 87 eventos demo del catálogo a una base existente, ejecutar después `db/actualizacion_eventos.sql` (también idempotente; requiere las categorías y la cuenta `organizador@vive.test`).

## Aplicación móvil (Flutter)

```bash
cd mobile
flutter pub get
flutter run -d chrome        # verla en el navegador, sin emulador
flutter run                  # Android/iOS con un dispositivo o emulador conectado
flutter test                 # pruebas de formato, modelo, portadas y widgets
```

También se puede lanzar desde la raíz con `npm run mobile` (abre la app en Chrome).

- En escritorio/web apunta a `http://localhost:4000`; en el emulador de Android usa `http://10.0.2.2:4000`.
- Para compilar APK hace falta aceptar las licencias del SDK: `flutter doctor --android-licenses`.
- Permisos ya declarados: internet y ubicación (Android Manifest e Info.plist). El tráfico HTTP local está permitido solo para desarrollo.
- En el detalle del evento, **Cómo llegar** permite usar la ubicación real del celular (GPS) o buscar una dirección, lugar o barrio; el mapa dibuja el recorrido por carretera, marca el origen y el destino y muestra distancia y tiempo estimado en carro. La búsqueda de direcciones usa Nominatim y el recorrido usa el servidor público de rutas OSRM (datos de OpenStreetMap, sin llave de API).
- En **Explorar**, el botón de filtros (icono de ajustes) permite ordenar por fecha, menor precio o más cercanos, filtrar por municipio y, con «Cerca de mí» activo, limitar el radio a 5, 10, 20 o 50 km. La línea de resumen muestra los filtros aplicados y el icono se marca cuando hay alguno activo.
- En **Explorar** también se puede cambiar entre lista, mapa y **calendario** (icono de calendario). El calendario muestra el mes con puntos de color en los días con eventos, permite moverse entre meses y, al tocar un día, lista los eventos de esa fecha respetando los filtros y la búsqueda activos.
- En las tarjetas de evento y en el detalle, el corazón guarda el evento en **Guardados** (disponible en Mi cuenta). Sin sesión, el corazón lleva al ingreso; los eventos guardados se pueden abrir, reservar o quitar en cualquier momento.
- La aplicación móvil usa la identidad visual **GuaneGo** (verde azulado, terracota y fondo crema) en todas sus pantallas: Explorar, la pestaña Mapa, el Detalle del evento, Entrar/Registro, Para ti, Reservas, Cuenta/Guardados, Cómo llegar, la hoja de filtros, el calendario y el corazón de favoritos. La hoja de filtros tiene título oscuro, chips blancos con borde cálido y en verde azulado con texto blanco al seleccionarse, y el botón terracota «Aplicar filtros»; el calendario marca el día seleccionado en verde azulado, el día de hoy en durazno con borde verde azulado y los días con eventos en texto oscuro; el corazón de Guardados es terracota cuando el evento está guardado y gris suave cuando no.
- **Explorar** abre con la tarjeta «Destacado» del primer evento (portada grande, etiqueta «Destacado», corazón de Guardados, categoría, título, fecha, lugar, cupos y precio), sigue la sección «Para ti» con recomendaciones en carrusel con portada y corazón, después la sección «Lugares turísticos» (título con píldora del número de lugares, subtítulo «Atractivos de Santander para sumar a tu plan» y carrusel horizontal de tarjetas con portada por temática, etiqueta de temática y municipio) y debajo «Próximos eventos» con tarjetas ilustradas; conserva el buscador, las categorías, el botón «Cerca de ti», los filtros, el cambio entre lista, mapa y calendario, y el corazón de Guardados. Si la búsqueda no tiene eventos, la sección de lugares sigue visible.
- **Ficha del lugar turístico** (`PantallaLugar`): cabecera ilustrada con el botón «Volver», etiquetas de temática y municipio, título, distancia si se conoce, descripción, mapa OpenStreetMap con el pin verde del lugar, atribución «© colaboradores de OpenStreetMap», botón «Iniciar ruta» que abre **Cómo llegar** con ese lugar como destino, tarjeta «Datos del lugar» (municipio, temática, coordenadas y fuente citada con su enlace) y la nota de que horarios, acceso y tarifas pueden cambiar. Se abre desde una tarjeta del carrusel de Explorar o desde «Ver ficha» en el Mapa.
- Cada evento se ilustra con una portada por categoría (cultural, musical, gastronómico, deportivo, turístico y artesanal) guardada en `mobile/assets/portadas/`. Si la API trae `imagen_url`, se muestra esa fotografía y, si no carga, vuelve la ilustración de la categoría. La misma portada aparece en las tarjetas de Explorar y Para ti, en los guardados, en el detalle, en la tarjeta inferior del mapa y como miniatura en Reservas.
- La pestaña **Mapa** muestra los eventos con pines terracota que llevan el icono de su categoría (verde azulado el seleccionado) sobre OpenStreetMap, botón flotante «Centrar en mi ubicación», buscador «Buscar en el mapa», chips para filtrar a 10 km de tu ubicación, «Esta semana», por categoría y **«Lugares turísticos»**, y una tarjeta inferior con la portada, el título y los botones «Iniciar ruta» (abre **Cómo llegar** con ese destino) y «Ver detalle» del evento seleccionado. Con el chip «Lugares turísticos» activo se agregan los pines verdes de los lugares (con el icono de su temática), el buscador también filtra los lugares por nombre, municipio o descripción, la cámara encuadra eventos y lugares, y al tocar un pin de lugar la tarjeta inferior muestra su portada, temática, municipio, distancia y los botones «Iniciar ruta» y «Ver ficha». La barra inferior mantiene Explorar, Mapa, Para ti, Reservas y Cuenta.
- El **Detalle del evento** tiene cabecera con la portada del evento y un degradado suave, el botón «Volver» y el corazón de Guardados sobre la imagen, etiqueta de categoría en verde azulado, título, fecha, lugar y distancia; tarjeta «Cupos disponibles» con barra; descripción; tarjeta «Detalles del evento» (fecha y hora, termina, lugar y dirección, aforo y precio); mapa de ubicación con «Cómo llegar»; y barra inferior fija con el selector de personas («−» / «+»), el total, el botón «Reservar mi cupo» (o «Evento lleno») y la nota «La reserva no incluye pagos.».
- **Entrar / Crear cuenta** muestra la marca GuaneGo, el título «Descubre los eventos de Santander», las píldoras «Entrar» y «Crear cuenta», los campos de ingreso o registro y, al crear la cuenta, los chips «¿Qué te interesa?» con las categorías reales de la API (se envían como preferencias para las recomendaciones). Conserva el aviso de que la app es solo para visitantes, las casillas de aviso de privacidad (Ley 1581 de 2012) y mayoría de edad, la cuenta de demostración y el botón fijo de ingreso o registro; la contraseña nueva pide mínimo 8 caracteres, igual que el servidor.
- La pestaña **Para ti** tiene cabecera «Para ti» con el botón «Usar mi ubicación» / «Ubicación activa», tarjeta durazno «Hecho para ti» con el saludo «Hola, <nombre>.» cuando hay sesión, el título y la explicación de cómo se ordenan las recomendaciones, tarjeta «Tus intereses» con los chips de categorías (al tocarlos se recalculan las recomendaciones y, con sesión, se guardan como preferencias; al iniciar sesión se cargan los intereses guardados del visitante) y la sección «Recomendados para ti» con el número de planes y las tarjetas de eventos con su portada, sus motivos («Coincide con tus intereses», «Muy pronto», distancia) y el corazón de Guardados; conserva el deslizar para actualizar y los estados de carga, error con «Reintentar» y sin recomendaciones.
- La pestaña **Reservas** («Mis reservas») muestra la píldora con el número de reservas próximas, las secciones «Próximas (N)» ordenadas por fecha y «Anteriores y canceladas (N)», y tarjetas con la portada del evento, el punto de color y el nombre de la categoría, la etiqueta de estado (Confirmada, Asistida o Cancelada), el título, el lugar y municipio, la fecha con hora, los cupos con el precio total, el código de la reserva resaltado y el botón «Cancelar reserva» con su diálogo de confirmación en las reservas confirmadas que aún no han pasado. Sin reservas muestra la invitación, su ilustración y el botón «Explorar eventos», que lleva a la pestaña Explorar; sin sesión invita a ingresar; conserva el deslizar para actualizar y los estados de carga, error con «Reintentar» y sin reservas.
- La pestaña **Cuenta** («Mi cuenta») sin sesión muestra la tarjeta «Tu cuenta en GuaneGo» con tres beneficios (reserva tu cupo en segundos, guarda tus eventos favoritos, recomendaciones según tus intereses) y el botón «Ingresar o crear cuenta». Con sesión muestra la tarjeta de perfil en durazno (inicial, nombre, correo y etiqueta «Visitante») y dos tarjetas con filas de icono: municipio, «Intereses y preferencias» (resumen de categorías; al tocarla abre la pestaña Para ti para editarlas) y «Eventos guardados» (con el número de guardados y acceso a la pantalla Guardados), y «Eliminar mi cuenta» (con su diálogo de confirmación) y «Cerrar sesión» en rojo; al pie va la nota del trabajo de grado. La pantalla **Guardados** tiene el botón «Volver», el título «Guardados» con la píldora de eventos, la lista «Eventos guardados (N)» con las tarjetas de eventos (se abren en el Detalle y se pueden quitar con el corazón en el momento) y conserva la invitación sin sesión, el deslizar para actualizar y los estados de carga, error con «Reintentar» y vacío.
- La pantalla **Cómo llegar** funciona igual para un evento o para un lugar turístico: tiene el botón «Volver» y el título «Cómo llegar»; una tarjeta blanca con el icono, nombre y municipio del destino, el campo «Escribe una dirección, barrio o lugar» con el botón «Buscar dirección» (lupa y spinner mientras busca), el botón «Usar mi ubicación actual», el aviso cuando no hay resultados y la lista de lugares encontrados; debajo, el mapa con el recorrido, los marcadores de origen y destino, y tarjetas superiores de ayuda, de ruta («X km · Y min en carro» y «Desde: …», o «Ya estás en el lugar» / «Ya estás en el lugar del evento») con el botón **«Iniciar ruta»**, y de error con «Reintentar». Al tocar «Iniciar ruta» la pantalla entra en modo navegación como un navegador GPS: el título cambia a «En ruta», aparece el panel «EN RUTA» con la distancia y el tiempo restantes y el botón «Finalizar», el mapa sigue la posición del celular con el icono de navegación, la ruta se recalcula al desviarse más de 60 m y, al llegar a 30 m o menos del destino, se muestra el panel «Llegaste» con «Has llegado al evento» o «Has llegado al lugar» y el botón «Finalizar». Si el GPS falla un momento, la ruta no se cierra: avisa «La señal de ubicación está inestable. Seguimos intentando.» y vuelve a suscribirse a la ubicación a los 3 segundos. Conserva la lógica de GPS, Nominatim y OSRM.

## Despliegue en la nube

Para que la aplicación funcione fuera de la red local (datos móviles u otra Wi-Fi), la API y la base necesitan una dirección pública. El backend ya lee `PORT` y `DATABASE_URL` del entorno, acepta SSL y el repositorio incluye `render.yaml` para desplegar la API.

1. **Base en Supabase** (PostgreSQL con PostGIS)
   - Crear un proyecto en supabase.com y ejecutar en el editor SQL: `create extension if not exists postgis;`
   - Si la base ya existía antes de las casillas de privacidad, ejecutar también `db/actualizacion_privacidad.sql` en el SQL Editor (agrega las columnas de consentimiento y mayoría de edad).
   - Si la base ya existía antes de los eventos guardados, ejecutar también `db/actualizacion_favoritos.sql` en el SQL Editor (crea la tabla `favoritos`).
   - Si la base ya existía antes de los lugares turísticos, ejecutar también `db/actualizacion_lugares.sql` en el SQL Editor (crea `lugares_turisticos` y carga el catálogo de 89 lugares) y, para sumar los 87 eventos demo del catálogo, `db/actualizacion_eventos.sql` (ambos idempotentes). En el despliegue normal de Render solo se publica `backend/`, por eso `seed.js` carga los lugares directamente y no depende de `db/`.
   - Copiar la cadena **Session pooler** (host `...pooler.supabase.com`, puerto `5432`).
   - Cargar el esquema y los datos demo desde el PC:
     ```bash
     export DATABASE_URL="postgresql://postgres.<ref>:<clave>@<region>.pooler.supabase.com:5432/postgres"
     "/c/Program Files/PostgreSQL/18/bin/psql.exe" "$DATABASE_URL" -f db/schema.sql
     npm run seed
     ```
2. **Repositorio en GitHub**: crear un repositorio vacío en github.com y subir el proyecto (`git remote add origin ...` y `git push -u origin main`).
3. **API en Render**: New → Blueprint, elegir el repositorio (toma `render.yaml`). Pegar `DATABASE_URL` y dejar que Render genere `JWT_SECRET`. Al terminar, verificar `https://<servicio>.onrender.com/api/salud`.
4. **Clientes**: recompilar la APK con la URL pública:
   ```bash
   cd mobile
   flutter build apk --release --dart-define=API_URL=https://<servicio>.onrender.com
   ```
   La web puede usar la API pública con `VITE_API_URL=https://<servicio>.onrender.com npm run web`.

El plan gratuito de Render duerme el servicio tras 15 minutos sin uso (el primer acceso tarda cerca de un minuto) y Supabase pausa los proyectos gratuitos tras una semana de inactividad. Las cuentas, el `.env` y el clúster local no se versionan.

Para evitar que Render duerma: el repositorio incluye `.github/workflows/ping.yml` (consulta `/api/salud` cada 5 minutos), pero GitHub retrasa los cron de forma variable. Para una cadencia fija de 5 minutos, habilita `pg_cron` y `pg_net` en Supabase (Database → Extensions) y ejecuta `db/despertar_api.sql` en el SQL Editor.

## Cuentas demo

| Interfaz | Rol | Correo | Contraseña |
| --- | --- | --- | --- |
| Versión web | Organizador | `organizador@vive.test` | `Demo1234` |
| Aplicación móvil | Visitante | `visitante@vive.test` | `Demo1234` |

Si se intenta usar la cuenta de visitante en la web (o la de organizador en la app), el inicio de sesión se rechaza con un aviso que remite a la interfaz correcta.

## API

```
POST   /api/auth/registro          crear cuenta
POST   /api/auth/login             iniciar sesión (JWT, 2 horas por defecto)
GET    /api/auth/perfil            perfil e intereses
PUT    /api/auth/perfil            actualizar nombre, municipio, preferencias
DELETE /api/auth/perfil            eliminar la cuenta y los datos personales (HU-21)

GET    /api/eventos                filtros: q, categoria, municipio, desde, hasta, lat, lng, radio, orden, limite (por defecto 200, máximo 300)
GET    /api/eventos/:id            detalle
POST   /api/eventos                crear (organizador)
PUT    /api/eventos/:id            editar (dueño)
DELETE /api/eventos/:id            cancelar (dueño)
GET    /api/mis-eventos            resumen del panel
GET    /api/eventos/:id/asistentes lista de inscritos (dueño)

POST   /api/eventos/:id/reservas   reservar (control de aforo con SELECT … FOR UPDATE)
GET    /api/mis-reservas           reservas del usuario
DELETE /api/reservas/:id           cancelar antes del inicio

GET    /api/favoritos              eventos guardados del visitante
POST   /api/favoritos/:eventoId    guardar evento (idempotente)
DELETE /api/favoritos/:eventoId    quitar de guardados

GET    /api/lugares                catálogo público activo; filtros: q, tematica, municipio, lat, lng, limite (por defecto 200, máximo 300)
GET    /api/lugares/:id            detalle de un lugar
GET    /api/mis-lugares            todos los lugares (organizador), incluidos los inactivos
POST   /api/lugares                registrar lugar (organizador)
PUT    /api/lugares/:id            editar o activar/desactivar lugar (organizador)
DELETE /api/lugares/:id            eliminar lugar (organizador)

GET    /api/recomendaciones        categorías + lat/lng opcionales
GET    /api/categorias             categorías con conteo
GET    /api/municipios             municipios con conteo
GET    /api/salud                  estado del servicio y de la base
```

## Decisiones técnicas

- **Geolocalización**: columna `geography(Point,4326)` generada desde `lat`/`lng`, índice GiST y `ST_DWithin` para el radio. El mapa de la aplicación móvil usa flutter_map con teselas de OpenStreetMap, sin llaves de API. El recorrido hasta el evento se pide a OSRM (perfil de carro) y la dirección escrita se geocodifica con Nominatim; si alguno no responde, la pantalla lo informa y permite reintentar sin bloquear el resto de la app.
- **Aforo**: la reserva abre transacción, bloquea la fila del evento con `FOR UPDATE`, suma las reservas confirmadas y rechaza si se excede el aforo. Un índice único parcial impide dos reservas activas del mismo usuario en el mismo evento.
- **Guardados**: tabla `favoritos` con clave primaria `(usuario_id, evento_id)` y borrado en cascada al eliminar la cuenta o el evento; guardar es idempotente (`ON CONFLICT DO NOTHING`) y la lista solo devuelve eventos publicados que aún no han empezado.
- **Recomendaciones**: reglas explicables (45 puntos por categoría de interés, hasta 35 por cercanía, 25 por evento en los próximos 7 días), sin aprendizaje automático, como plantea la propuesta. Se excluyen los eventos sin cupo disponible. La interfaz muestra el puntaje y los motivos.
- **Seguridad**: contraseñas con bcrypt, JWT con secreto obligatorio (`JWT_SECRET`) y vigencia de 2 horas configurable con `JWT_EXPIRA`, validación con zod, consultas parametrizadas y control de propiedad en cada operación del organizador.
- **Privacidad**: el registro exige aceptar el aviso de privacidad y confirmar la mayoría de edad; el consentimiento queda con fecha en `usuarios` (`acepta_privacidad`, `acepta_privacidad_en`, `mayor_edad`). El visitante puede eliminar su cuenta y sus datos desde la app (`DELETE /api/auth/perfil`, borrado en cascada). El inicio de sesión se bloquea 15 minutos tras 5 intentos fallidos. CORS solo admite orígenes locales y los declarados en `CORS_ORIGINS`.
- **Separación por rol**: el panel web solo admite organizadores y la app solo visitantes; ambos validan el rol al iniciar sesión y al cargar una sesión guardada.
- **Lugares turísticos**: tabla `lugares_turisticos` con `geography(Point,4326)` generada, índice GiST para distancias (`ST_Distance`) y unicidad por `(lower(nombre), lower(municipio))` para evitar duplicados. La temática se restringe a `naturaleza`, `patrimonio`, `aventura` o `mirador`. Cada lugar exige fuente y URL de la fuente: los 14 lugares iniciales (Barichara, Guane, Panachi, Mesa de los Santos, El Gallineral, Cascada de Juan Curí, Cerro del Santísimo, Girón, El Socorro, Zapatoca, Cueva del Nitro, Santurbán, Yariguíes y Ciénaga de San Silvestre) tienen coordenadas y descripción tomadas de Wikipedia u OpenStreetMap, y los 75 lugares nuevos del catálogo (`backend/scripts/catalogo_santander.js`) son puntos de interés reales de OpenStreetMap validados dentro del polígono de su municipio, con su enlace de mapa; entre todos cubren los 87 municipios de Santander. Son datos públicos citados de contexto, no datos primarios de la investigación. El catálogo es compartido: cualquier organizador autenticado puede registrar, editar, ocultar o eliminar lugares, y la app solo muestra los activos.
- **Sin datos simulados de la investigación**: los 97 eventos (10 base y 87 del catálogo, uno por municipio) y las cuentas son datos de demostración del producto, no respuestas de organizadores ni de visitantes. Los datos primarios provienen del formulario publicado.

## Estado

- [x] Base de datos y datos demo
- [x] API de los cuatro módulos
- [x] Panel web del organizador (React)
- [x] Aplicación móvil del visitante (Flutter) contra la misma API
- [ ] Documento de requerimientos y arquitectura
- [ ] Prototipos de pantalla de HU-06 (panel web y app móvil por separado)
- [ ] Pruebas funcionales y validación con usuarios (SUS)
