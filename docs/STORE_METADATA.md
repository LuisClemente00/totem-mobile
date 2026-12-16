# Datos de ficha de tienda — TOTEM

Documento de preparación. No publicar una ficha con los campos pendientes ni tratar los textos de ejemplo como declaraciones legales definitivas.

## Identidad propuesta

| Campo | Estado |
|---|---|
| Nombre visible | TOTEM |
| Descripción corta | Juego de reflejos multijugador. |
| Versión del código | 0.1.0 |
| Build actual declarada | 1 |
| Idioma principal | Español |
| Categoría sugerida | Juegos / Casual o Party (confirmar en cada tienda) |
| Package ID Android | Pendiente de decisión |
| Bundle ID iOS | Pendiente de decisión |
| Nombre legal del vendedor | Pendiente de confirmar |
| URL pública de privacidad | Pendiente |
| URL pública de soporte | Pendiente |
| Web oficial | Pendiente |

Los identificadores de aplicación son permanentes a efectos prácticos de publicación. Elegirlos después de confirmar el dominio o la identidad de publicación, y usar el mismo identificador en CI, firma y tiendas.

## Descripción de producto — borrador

**Descripción corta**

Mira, reacciona y atrapa. Un juego de reflejos para compartir con 2 a 8 jugadores.

**Descripción larga**

TOTEM es un juego social de reflejos en el que cada jugador participa desde su propio móvil. Cread una sala, reunid de 2 a 8 jugadores y preparaos para reaccionar cuando aparezca el momento de atrapar el tótem.

- Partidas multijugador con salas privadas mediante código.
- Acceso como invitado, sin crear una cuenta tradicional.
- Detección de movimiento para realizar la acción de captura.
- Cartas, duelos, efectos especiales y partidas sincronizadas.
- Música y efectos de sonido originales.

Se necesita conexión a Internet para crear salas y sincronizar las partidas online.

## Datos y privacidad: inventario preliminar

Confirmar contra el comportamiento final de la app y la configuración real de Supabase antes de rellenar los formularios de Google Play y App Store.

| Dato | Motivo / uso |
|---|---|
| Identificador de usuario anónimo de Supabase | Mantener la sesión de invitado y asociar al jugador con su sala/partida. |
| Nombre visible elegido por el jugador | Mostrar al jugador en la sala y partida. |
| Identificador/código y configuración de sala | Crear, localizar y sincronizar la sala. |
| Estado de jugadores, preparación y asiento | Coordinar el lobby. |
| Marcas de presencia `last_seen_at` | Mostrar conexión/desconexión y recuperar el control de una sala de espera. |
| Estado y eventos de partida | Sincronizar turnos, cartas, duelos y resultados. |
| Datos técnicos de conexión | Necesarios para las solicitudes al servicio Supabase; revisar logs y retención reales. |

No declarar que no se recopilan datos: el juego utiliza cuentas anónimas y almacena datos de sala y partida en el backend. Revisar también las políticas de retención y eliminación, las transferencias internacionales y los proveedores/subencargados aplicables.

## Permisos y capacidades

- **Internet:** necesario para autenticación anónima, salas y sincronización.
- **Sensores de movimiento:** el acelerómetro se utiliza para detectar la sacudida que activa la captura. Explicar este uso claramente en la ficha y en la interfaz.
- **Audio:** reproducción de música y efectos. No requiere permiso de micrófono.
- No solicitar acceso a cámara, contactos, ubicación o micrófono si no existe una función que lo necesite.

## Material gráfico pendiente

- Icono de aplicación cuadrado, legible a tamaños pequeños y sin marcas de terceros.
- Pantalla de lanzamiento.
- Capturas reales de iPhone y Android con interfaz final.
- Imagen destacada / gráficos promocionales que exija cada tienda.
- Vídeo promocional opcional.

## Antes de enviar a revisión

- Confirmar package ID y Bundle ID.
- Confirmar vendedor/desarrollador y datos de contacto.
- Publicar política de privacidad y página de soporte.
- Completar formularios de privacidad y seguridad de datos basándose en el inventario real.
- Completar clasificación por edades y cuestionarios de contenido.
- Confirmar países, disponibilidad y modelo de monetización (si se añade).
- Confirmar que el nombre y los recursos gráficos no infringen marcas de terceros.
- Probar en dispositivos físicos y cerrar incidencias de sensores, audio, reconexión y accesibilidad.
- Generar builds firmadas y distribuir primero por Play testing interno y TestFlight.
