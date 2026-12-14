import 'dart:async';
import 'dart:math' as math;
import 'package:sensors_plus/sensors_plus.dart';

/// Umbral provisional: calibrar con pruebas físicas en iOS y Android.
class ShakeDetector {
  ShakeDetector({this.threshold = 19.0, this.cooldown = const Duration(milliseconds: 700)});
  final double threshold;
  final Duration cooldown;
  StreamSubscription<AccelerometerEvent>? _subscription;
  DateTime? _lastTrigger;

  void start(void Function() onShake) {
    stop();
    _subscription = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
      final magnitude = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      if ((magnitude - 9.8).abs() < threshold) return;
      final now = DateTime.now();
      if (_lastTrigger == null || now.difference(_lastTrigger!) >= cooldown) {
        _lastTrigger = now;
        onShake();
      }
    });
  }

  void stop() { _subscription?.cancel(); _subscription = null; }
  void dispose() => stop();
}
