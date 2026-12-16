# Preparación de publicación — TOTEM

Este documento separa lo que ya está preparado de lo que necesita decisiones del propietario y validación en dispositivos reales.

## Estado técnico

- [x] Flutter/Dart como aplicación multiplataforma.
- [x] Supabase con sesiones anónimas; no requiere registro del jugador.
- [x] Clave cliente publishable mediante `--dart-define`; nunca incluir `service_role`.
- [x] Sala, lobby y partida con estado remoto.
- [x] Heartbeat de presencia para distinguir jugadores conectados y desconectados.
- [x] Recuperación del estado de partida al volver a primer plano.
- [x] Recuperación de anfitrión en salas de espera cuando el anfitrión lleva más de 60 segundos desconectado y hay otro jugador activo.
- [x] Restauración de permisos de anfitrión al recuperar una sesión existente.
- [x] Música y efectos originales generados localmente.
- [x] Borrador de ficha de tienda e inventario preliminar de datos en `docs/STORE_METADATA.md`.
- [x] Reglas de Git para excluir keystores, certificados y credenciales de firma.
- [ ] Generar los proyectos nativos iOS y Android (`flutter create --platforms=ios,android .`).
- [ ] Definir identificadores definitivos de paquete Android y bundle ID iOS.
- [ ] Configurar firma Android (keystore) y certificados/perfiles Apple.
- [ ] Crear icono final y splash screen.
- [ ] Añadir política de privacidad pública y URL de soporte.
- [ ] Revisar permisos, privacidad y declaraciones de datos de ambas tiendas.
- [ ] Probar rendimiento, audio, vibración, acelerómetro y reconexión en dispositivos físicos.
- [ ] Validar y completar la ficha, capturas, clasificación por edades y declaraciones de privacidad con los datos definitivos.
- [ ] Generar builds firmadas y subirlas a pruebas internas/TestFlight antes de publicar.

## Android — Google Play

1. Crear la aplicación en Play Console.
2. Confirmar el applicationId definitivo antes de firmar la primera versión.
3. Crear y guardar el upload keystore fuera del repositorio.
4. Configurar firma en CI mediante secretos cifrados.
5. Generar Android App Bundle (.aab), no publicar un APK de depuración.
6. Completar ficha, clasificación, seguridad de datos y política de privacidad.
7. Distribuir primero por prueba interna y luego por los tracks de revisión.

## iOS — App Store

1. Confirmar el Bundle Identifier definitivo.
2. Crear la ficha en App Store Connect.
3. Configurar Team, certificados y provisioning profiles.
4. Revisar permisos y privacidad; no solicitar permisos que el juego no necesite.
5. Generar archive firmado en macOS y distribuir por TestFlight.
6. Completar capturas, descripción, edad, privacidad y datos de contacto.
7. Enviar a revisión cuando las pruebas de TestFlight estén cerradas.

## Decisiones que no deben inventarse

- Nombre de desarrollador que aparecerá en las tiendas.
- Identificador de paquete y Bundle ID.
- URL pública de privacidad y soporte.
- Icono y material gráfico definitivo.
- Países de distribución y clasificación por edades.

## Comando inicial cuando se vaya a preparar el entorno nativo

```bash
flutter create --platforms=ios,android .
flutter pub get
```

Después se configurarán los identificadores y la firma. No guardar claves privadas, keystores ni certificados en Git.
