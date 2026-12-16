# TOTEM Mobile

Juego social multijugador para iOS y Android, desarrollado con Flutter/Dart y Supabase.

## Estado actual

El repositorio contiene una primera versión funcional de la estructura de aplicación y un prototipo del flujo multijugador:

- Acceso como invitado mediante Supabase Auth.
- Creación de salas con código y entrada de jugadores.
- Lobby sincronizado en tiempo real.
- Presencia de jugadores mediante heartbeat seguro; el lobby muestra quién está en línea.
- Recuperación de la última sala o partida al volver a abrir la app.
- Sincronización del estado de partida y reintento de presencia al volver a primer plano.
- Inicio de partida por parte del anfitrión.
- Transición automática del resto de jugadores a la partida.
- Reparto servidor-autoritativo de una baraja de 72 cartas.
- Turnos secuenciales validados por el servidor y sincronizados entre jugadores.\n- Avance de turnos compatible con el sentido de juego almacenado en el servidor.\n- Contador de rondas actualizado al completar cada vuelta de jugadores.\n- Clasificación en directo basada en duelos ganados por cada jugador.
- Duelos automáticos al revelar símbolos coincidentes.
- Detección provisional de sacudidas con el acelerómetro durante los duelos.
- Envío de intentos de captura al servidor, que decide el ganador.

**Todavía no es una versión final del juego.** Faltan las reglas completas, baraja y cartas, sistema de puntuación, penalizaciones, final de partida, pruebas físicas y publicación en tiendas.

## Requisitos

- Flutter estable (Dart 3.3 o superior).
- Proyecto Supabase configurado.
- Auth > Providers > Anonymous sign-ins activado.

## Ejecutar en local

Primero genera los proyectos nativos:

```bash
flutter create --platforms=ios,android .
flutter pub get
```

Después ejecuta la app pasando la URL y la publishable key de Supabase:

```bash
flutter run --dart-define=SUPABASE_URL=https://cjhxibpncszxkvoinxae.supabase.co --dart-define=SUPABASE_ANON_KEY=TU_PUBLISHABLE_KEY
```

No incluyas nunca una clave `service_role` o secret key en la aplicación móvil. La publishable key está diseñada para utilizarse en el cliente, junto con RLS.

## Tecnologías

- Flutter y Dart.
- Supabase Auth (sesiones anónimas).
- PostgreSQL y funciones RPC.
- Supabase Realtime.
- `sensors_plus` para el acelerómetro.
- `uuid` para identificar de forma única cada intento de captura.
- `audioplayers` para reproducir música y efectos originales generados localmente.

## Estructura

- `lib/main.dart`: inicialización.
- `lib/screens/`: inicio, sala y partida.
- `lib/services/`: Supabase, salas, juego y acelerómetro.
- `test/`: pruebas de widgets.
- `.github/workflows/`: integración continua.

## Primera baraja original

La primera propuesta de TOTEM incluye 72 cartas:

- 32 símbolos originales, con dos copias de cada uno (64 cartas).
- 8 cartas de acción con efectos propios.
- Variantes cosméticas de color y orientación; la coincidencia se calcula por el identificador del símbolo, no por el color.
- Mazo mezclado y reproducible en pruebas mediante semilla.

Las cartas de acción iniciales son Pulso, Eclipse, Espejo, Vórtice, Amparo, Eco, Revuelo y Comodín. Sus efectos están documentados en el catálogo Dart y requieren integración con las reglas autoritativas del servidor antes de considerarse reglas definitivas.

## Próximos hitos

1. Definir y activar los ocho efectos de acción en el motor autoritativo (sus cartas ya están en el mazo, pero aún no aplican efectos).
2. Completar penalizaciones, protección, puntuación y condición de victoria.
3. Añadir reconexión y gestión de abandono de jugadores.
4. Calibrar el detector de sacudidas en iPhone y Android.
5. Ejecutar pruebas multijugador con dispositivos reales.
6. Preparar iconos, sonidos, privacidad y publicación.

## Animaciones y respuesta háptica

La primera capa visual animada incluye:
- Entrada de cartas con deslizamiento, escala y aparición gradual.
- Giro 3D para revelar/ocultar cada carta.
- Resplandor pulsante opcional para destacar coincidencias.
- Tótem central con pulso, aura y anillo giratorio durante el duelo.
- Transiciones de estado y efecto de victoria/resultado tras confirmación del servidor.
- Respuesta háptica al inicio de duelo y al recibir un resultado confirmado.
- Efecto reutilizable de desplazamiento de carta para futuras penalizaciones.

Las animaciones de penalización y transferencia están preparadas como componentes visuales, pero no se disparan todavía: el backend actual aún no genera eventos de penalización ni transfiere cartas. Tampoco se ha añadido una cuenta atrás sincronizada; para que sea justa en partidas online debe programarse desde el servidor y no arrancar con relojes locales independientes.
