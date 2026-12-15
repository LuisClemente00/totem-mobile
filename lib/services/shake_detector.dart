import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import 'monotonic_clock.dart';

/// Detects sharp movement using linear acceleration.
class ShakeDetector {
  ShakeDetector({
    this.threshold = 13.0,
    this.cooldown = const Duration(milliseconds: 1100),
  });

  final double threshold;
  final Duration cooldown;

  StreamSubscription<UserAccelerometerEvent>? _subscription;
  int? _lastTriggerMicros;

  void start(void Function(int detectedAtMicros) onShake) {
    stop();
    _lastTriggerMicros = null;

    _subscription = userAccelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((event) {
      final magnitude = math.sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );
      if (magnitude < threshold) return;

      final now = MonotonicClock.microseconds;
      final previous = _lastTriggerMicros;
      if (previous != null &&
          now - previous < cooldown.inMicroseconds) return;

      _lastTriggerMicros = now;
      onShake(now);
    }, onError: (_) {});
  }

  void stop() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  void dispose() => stop();
}
