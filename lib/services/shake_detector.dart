import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Detector inicial basado en aceleración lineal (sin gravedad).
/// El umbral debe calibrarse con pruebas reales en iPhone y Android.
class ShakeDetector {
  ShakeDetector({
    this.threshold = 13.0,
    this.cooldown = const Duration(milliseconds: 1100),
  });

  final double threshold;
  final Duration cooldown;

  StreamSubscription<UserAccelerometerEvent>? _subscription;
  DateTime? _lastTrigger;

  void start(void Function(DateTime detectedAt) onShake) {
    stop();
    _lastTrigger = null;

    _subscription = userAccelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        final magnitude = math.sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );

        if (magnitude < threshold) return;

        final now = DateTime.now();
        final previous = _lastTrigger;
        if (previous != null && now.difference(previous) < cooldown) return;

        _lastTrigger = now;
        onShake(now.toUtc());
      },
      onError: (_) {
        // Si el sensor no está disponible, la pantalla mantiene el control manual.
      },
    );
  }

  void stop() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  void dispose() => stop();
}
