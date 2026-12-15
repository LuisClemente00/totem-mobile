/// Monotonic process clock shared by sensor detection and server synchronization.
class MonotonicClock {
  MonotonicClock._();

  static final Stopwatch _watch = Stopwatch()..start();

  static int get microseconds => _watch.elapsedMicroseconds;
}
