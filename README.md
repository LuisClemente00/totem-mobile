# TOTEM Mobile

Juego social multijugador para iOS y Android, desarrollado con Flutter/Dart y Supabase.

## Estado actual

El repositorio contiene el cliente Flutter, la lógica de juego y el backend multijugador de TOTEM:

- Acceso como invitado mediante Supabase Auth; no exige crear una cuenta.
- Creación y entrada en salas de 2 a 8 jugadores.
- Lobby sincronizado en tiempo real y presencia mediante heartbeat.
- Recuperación de sala/partida al volver a abrir la app.
- Reconexión al volver a primer plano y actualización periódica de respaldo.
- Transferencia del anfitrión si desaparece durante una sala de espera y otro jugador sigue activo.
- Mazo de 72 cartas y reglas de duelo, capturas, penalizaciones y efectos especiales en el servidor.
- Detección de sacudidas con el acelerómetro.
- Animaciones de cartas, tótem y resultados.
- Música y efectos de audio originales generados localmente.

**No es todavía una versión lista para publicar.** Los proyectos nativos iOS y Android no están incluidos en el repositorio. Faltan la configuración nativa, identidad de tienda, política de privacidad pública, material gráfico final y validación en dispositivos físicos.

## Requisitos

- Flutter estable con Dart 3.3 o superior.
- Proyecto Supabase configurado.
- Anonymous Sign-ins activado en Supabase Auth.

## Configuración local

Genera los proyectos nativos una vez desde la raíz del repositorio:

```bash
flutter create --platforms=ios,android .
```

Instala dependencias:

```bash
flutter pub get
```

Ejecuta pasando la URL y la publishable key de Supabase:

```bash
flutter run --dart-define=SUPABASE_URL=https://cjhxibpncszxkvoinxae.supabase.co --dart-define=SUPABASE_ANON_KEY=TU_PUBLISHABLE_KEY
```

No incluyas nunca una clave `service_role` o secret key en la aplicación móvil. La publishable key está diseñada para utilizarse en el cliente, junto con RLS.

## Tecnologías

- Flutter y Dart.
- Supabase Auth con sesiones anónimas.
- PostgreSQL y funciones RPC.
- Supabase Realtime.
- `sensors_plus` para el acelerómetro.
- `uuid` para identificar intentos de captura.
- `audioplayers` para música y efectos originales.

## Estructura

- `lib/main.dart`: inicialización.
- `lib/screens/`: inicio, sala y partida.
- `lib/services/`: Supabase, salas, juego, audio y sensores.
- `supabase/migrations/`: esquema y funciones del backend.
- `docs/`: preparación de publicación.

## Baraja y acciones

La baraja inicial contiene 72 cartas: 64 cartas de símbolos y 8 cartas especiales. Los efectos de acción se resuelven desde la lógica autoritativa del servidor. La coincidencia se calcula por identificador de símbolo, no por el color o la orientación cosmética.

## Animaciones y audio

La interfaz incluye entrada escalonada de cartas, revelado, resplandor y pulso del tótem, efecto de duelo y resultado. La música y los efectos son originales y se generan localmente; no se han incorporado pistas comerciales.

## Preparación de publicación

Consulta [docs/STORE_RELEASE_CHECKLIST.md](docs/STORE_RELEASE_CHECKLIST.md) y [docs/STORE_METADATA.md](docs/STORE_METADATA.md). Los identificadores de aplicación, certificados, perfiles de firma y URLs públicas deben definirse antes de generar builds de tienda.

No se deben guardar claves privadas, keystores, certificados ni secretos en Git.
