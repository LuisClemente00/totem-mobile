# TOTEM Mobile

Juego social multijugador para iOS y Android, desarrollado con Flutter/Dart y Supabase.

## Estado actual
Base inicial de aplicación: configuración Supabase, acceso anónimo, creación/unión a salas, lobby en tiempo real y prototipo de detección de sacudidas. Las reglas completas, baraja original, penalizaciones y resolución final de partidas siguen pendientes.

## Requisitos
- Flutter estable
- Proyecto Supabase configurado
- Auth > Providers > Anonymous sign-ins activado

## Ejecutar
```bash
flutter create --platforms=ios,android .
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://cjhxibpncszxkvoinxae.supabase.co --dart-define=SUPABASE_ANON_KEY=TU_PUBLISHABLE_KEY
```

Nunca incluyas una clave `service_role` en la aplicación. La publishable key sí puede utilizarse en el cliente móvil.

## Tecnologías
Flutter, Dart, Supabase Auth, PostgreSQL, Realtime y sensors_plus.

## Estructura
- `lib/main.dart`: inicialización
- `lib/screens/`: inicio, sala y partida
- `lib/services/`: Supabase, salas, juego y acelerómetro

El backend actual es una primera infraestructura. Antes de publicar se deben completar y probar las reglas de juego y la seguridad de todas las operaciones.
