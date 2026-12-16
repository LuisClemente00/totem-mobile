import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Generates a small original electronic soundscape locally. No remote audio
/// or copyrighted game assets are required.
class GameAudioService {
  GameAudioService._();

  static final GameAudioService instance = GameAudioService._();

  static const int _sampleRate = 22050;
  final AudioPlayer _musicPlayer = AudioPlayer();
  final List<AudioPlayer> _effectPlayers = [];
  bool musicEnabled = true;
  bool effectsEnabled = true;
  bool _musicStarted = false;

  Future<void> startMusic() async {
    if (!musicEnabled || _musicStarted) return;
    _musicStarted = true;
    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(0.24);
      await _musicPlayer.setSource(BytesSource(_musicLoop()));
      await _musicPlayer.resume();
    } catch (_) {
      _musicStarted = false;
    }
  }

  Future<void> stopMusic() async {
    await _musicPlayer.pause();
    _musicStarted = false;
  }

  Future<void> setMusicEnabled(bool enabled) async {
    musicEnabled = enabled;
    if (!enabled) {
      await _musicPlayer.pause();
      _musicStarted = false;
    } else {
      await startMusic();
    }
  }

  void setEffectsEnabled(bool enabled) {
    effectsEnabled = enabled;
  }

  Future<void> play(String effect) async {
    if (!effectsEnabled) return;
    final player = AudioPlayer();
    _effectPlayers.add(player);
    try {
      await player.setVolume(0.72);
      await player.setSource(BytesSource(_effect(effect)));
      player.onPlayerComplete.listen((_) {
        _effectPlayers.remove(player);
        player.dispose();
      });
      await player.resume();
    } catch (_) {
      _effectPlayers.remove(player);
      await player.dispose();
    }
  }

  Future<void> dispose() async {
    await _musicPlayer.dispose();
    for (final player in _effectPlayers) {
      await player.dispose();
    }
    _effectPlayers.clear();
  }

  Uint8List _musicLoop() {
    const seconds = 8.0;
    final count = (_sampleRate * seconds).round();
    final samples = List<double>.filled(count, 0);
    // A restrained, original minor-pentatonic pulse with a soft low drone.
    const notes = [110.0, 130.81, 146.83, 164.81, 196.0, 220.0];
    const beat = 0.5;
    for (var i = 0; i < count; i++) {
      final t = i / _sampleRate;
      final beatIndex = (t / beat).floor();
      final note = notes[(beatIndex * 3 + beatIndex ~/ 4) % notes.length];
      final phase = (t % beat) / beat;
      final attack = math.min(1.0, phase * 9);
      final release = math.min(1.0, (1 - phase) * 7);
      final env = attack * release;
      final pad = math.sin(2 * math.pi * note * t) * 0.12 +
          math.sin(2 * math.pi * note * 2 * t) * 0.035;
      final sub = math.sin(2 * math.pi * 55 * t) * 0.075;
      final sparkle = math.sin(2 * math.pi * note * 3 * t) *
          (0.012 + 0.012 * math.sin(2 * math.pi * 0.25 * t));
      samples[i] = (pad * env + sub + sparkle) * 0.72;
    }
    return _wav(samples);
  }

  Uint8List _effect(String effect) {
    final duration = switch (effect) {
      'capture' => 0.62,
      'penalty' => 0.72,
      'duel' => 0.58,
      'reveal' => 0.22,
      'special' => 0.48,
      'shield' => 0.52,
      'win' => 1.05,
      _ => 0.35,
    };
    final count = (_sampleRate * duration).round();
    final samples = List<double>.filled(count, 0);
    final frequencies = switch (effect) {
      'capture' => [440.0, 660.0, 880.0],
      'penalty' => [180.0, 130.0, 90.0],
      'duel' => [330.0, 495.0, 740.0],
      'reveal' => [620.0, 930.0],
      'special' => [392.0, 587.0, 784.0],
      'shield' => [520.0, 780.0, 1040.0],
      'win' => [523.25, 659.25, 783.99, 1046.5],
      _ => [440.0],
    };
    for (var i = 0; i < count; i++) {
      final t = i / _sampleRate;
      final progress = t / duration;
      final envelope = math.pow(1 - progress, effect == 'penalty' ? 1.15 : 0.72).toDouble();
      var value = 0.0;
      for (var n = 0; n < frequencies.length; n++) {
        final start = frequencies[n];
        final frequency = effect == 'penalty'
            ? start * (1 - progress * 0.18)
            : start;
        final local = math.sin(2 * math.pi * frequency * t);
        value += local / (n + 1);
      }
      if (effect == 'capture' || effect == 'duel' || effect == 'special') {
        value += math.sin(2 * math.pi * 42 * t) *
            math.exp(-progress * 13) * 0.65;
      }
      samples[i] = value * envelope * 0.23;
    }
    return _wav(samples);
  }

  Uint8List _wav(List<double> samples) {
    final dataLength = samples.length * 2;
    final bytes = ByteData(44 + dataLength);
    void writeText(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    writeText(0, 'RIFF');
    bytes.setUint32(4, 36 + dataLength, Endian.little);
    writeText(8, 'WAVE');
    writeText(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, _sampleRate, Endian.little);
    bytes.setUint32(28, _sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeText(36, 'data');
    bytes.setUint32(40, dataLength, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final sample = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      bytes.setInt16(44 + i * 2, sample, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
