// Plays raw 16-bit mono sound (PCM) straight to the speaker, the way the
// Gemini voices are made: no media player and no file decoding in between, so
// a line starts at once and ends cleanly. Used for the characters' Gemini
// voices and for Gemini Live. One sound at a time. The Android side is
// app/android_extra/MainActivity.kt.
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Gives a short fade in and fade out to a 16-bit little-endian sound, and cuts the silence at both ends,
/// so playback never starts or stops on a click. Returns a new buffer.
Uint8List smoothPcm(Uint8List pcm, int rate, {int fadeInMs = 8, int fadeOutMs = 45}) {
  final n = pcm.length ~/ 2;
  if (n == 0) return pcm;
  final src = ByteData.sublistView(pcm);
  // Trim near-silence at the ends (keeping a little air).
  const quiet = 120;
  var start = 0;
  while (start < n && src.getInt16(start * 2, Endian.little).abs() < quiet) {
    start++;
  }
  if (start >= n) return Uint8List(0); // all silence: nothing to play
  var end = n;
  while (end > start && src.getInt16((end - 1) * 2, Endian.little).abs() < quiet) {
    end--;
  }
  start = max(0, start - rate * 20 ~/ 1000);
  end = min(n, end + rate * 60 ~/ 1000);
  if (end <= start) return Uint8List(0);
  final out = ByteData((end - start) * 2);
  final fin = max(1, rate * fadeInMs ~/ 1000);
  final fout = max(1, rate * fadeOutMs ~/ 1000);
  final len = end - start;
  for (var i = 0; i < len; i++) {
    var v = src.getInt16((start + i) * 2, Endian.little).toDouble();
    if (i < fin) v *= i / fin;
    if (i > len - fout) v *= max(0, len - i) / fout;
    out.setInt16(i * 2, v.round().clamp(-32768, 32767), Endian.little);
  }
  return out.buffer.asUint8List();
}

/// The PCM samples of a 16-bit mono WAV file, and its sample rate. Null if it is not one.
({Uint8List pcm, int rate})? wavPcm(Uint8List bytes) {
  if (bytes.length < 46 || String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF') return null;
  final data = ByteData.sublistView(bytes);
  final rate = data.getUint32(24, Endian.little);
  final channels = data.getUint16(22, Endian.little);
  final bits = data.getUint16(34, Endian.little);
  if (bits != 16 || channels != 1 || rate == 0) return null;
  var off = 12;
  while (off + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(off, off + 4));
    final size = data.getUint32(off + 4, Endian.little);
    if (id == 'data') {
      final from = off + 8;
      final to = min(bytes.length, from + size) & ~1;
      return (pcm: Uint8List.sublistView(bytes, from, to), rate: rate);
    }
    off += 8 + size + (size & 1);
  }
  return null;
}

/// A soft breath or sigh, made from shaped noise, to play quietly before a line now and then so the tutor
/// sounds like a person. [sigh] is a longer, lower breath out. Same random [seed], same sound.
Uint8List breathPcm(int rate, {bool sigh = false, int seed = 0}) {
  final rnd = Random(seed);
  final inMs = sigh ? 380 : 300;
  final outMs = sigh ? 720 : 0;
  final n = rate * (inMs + outMs + 90) ~/ 1000;
  final out = ByteData(n * 2);
  final inN = rate * inMs ~/ 1000;
  final outN = rate * outMs ~/ 1000;
  // Two one-pole filters make a soft band of noise: airy breath in, lower breath out.
  var low = 0.0, lower = 0.0;
  for (var i = 0; i < n; i++) {
    final white = rnd.nextDouble() * 2 - 1;
    final inhale = i < inN;
    final a = inhale ? 0.35 : 0.18; // how much high sound passes
    low += a * (white - low);
    lower += 0.04 * (low - lower);
    final band = low - lower;
    double env;
    if (inhale) {
      final x = i / inN;
      env = sin(pi * x) * (0.6 + 0.4 * x);
    } else if (i < inN + outN) {
      final x = (i - inN) / outN;
      env = pow(sin(pi * min(1.0, x * 1.6)), 1.4).toDouble() * (1 - x * 0.5) * 0.9;
    } else {
      env = 0;
    }
    final v = band * env * (sigh ? 5200 : 4200);
    out.setInt16(i * 2, v.round().clamp(-32768, 32767), Endian.little);
  }
  return out.buffer.asUint8List();
}

/// Plays raw 16-bit mono sound through the app's own speaker player (Android: `scol/speaker`, an AudioTrack fed
/// from a background thread, as in the Scol by Google app). Sound can be given in pieces as it arrives (Gemini
/// Live) or whole. Between pieces the speaker plays silence, and at the end it is paused, emptied and closed
/// while still playing silence, so a line never ends on a crackle.
class PcmOut {
  PcmOut._();
  static final PcmOut instance = PcmOut._();

  static const _channel = MethodChannel('scol/speaker');

  int _rate = 24000;
  bool _active = false; // a speaker is open
  bool _finishing = false;
  int _gen = 0;
  Completer<void>? _drained;
  final Stopwatch _clock = Stopwatch();
  // When each piece starts playing (ms on the clock) and how many frames it has: gaps between pieces are not sound.
  final List<(int, int)> _pieces = [];
  int _endMs = 0;

  /// About how many frames of sound (not the silence between pieces) have been heard since [begin].
  int get framesPlayed {
    final now = _clock.elapsedMilliseconds;
    var played = 0;
    for (final (start, frames) in _pieces) {
      if (now <= start) break;
      played += min(frames, (now - start) * _rate ~/ 1000);
    }
    return played;
  }

  /// Starts a fresh sound: anything still playing from before is cut. [open] is kept for callers that send
  /// sound in pieces; every sound is open until [finish].
  Future<void> begin(int rate, {bool open = false}) async {
    await stop();
    final gen = ++_gen;
    _rate = rate;
    _pieces.clear();
    _endMs = 0;
    _finishing = false;
    _clock
      ..reset()
      ..start();
    try {
      await _channel.invokeMethod<void>('open', {'rate': rate});
      if (gen == _gen) _active = true;
    } catch (_) {
      _active = false; // no speaker (tests, web): stay silent
    }
  }

  /// Adds sound to play after what is already queued.
  void add(Uint8List pcm) {
    if (!_active || pcm.isEmpty) return;
    final now = _clock.elapsedMilliseconds;
    final frames = pcm.length ~/ 2;
    final start = max(now, _endMs);
    _pieces.add((start, frames));
    _endMs = start + frames * 1000 ~/ _rate;
    unawaited(_channel.invokeMethod<void>('write', {'pcm': pcm}).catchError((_) {}));
  }

  /// No more sound will come: the speaker closes once what was given has been heard.
  void finish() {
    if (!_active || _finishing) {
      if (!_active) _complete();
      return;
    }
    _finishing = true;
    final gen = _gen;
    _channel.invokeMethod<void>('finish').catchError((_) {}).whenComplete(() {
      if (gen != _gen) return;
      _active = false;
      _clock.stop();
      _complete();
    });
  }

  void _complete() {
    final d = _drained;
    _drained = null;
    if (d != null && !d.isCompleted) d.complete();
  }

  /// Completes when the sound has been heard to its end after [finish] (or when [stop] is called).
  Future<void> drained() {
    if (!_active) return Future.value();
    return (_drained ??= Completer<void>()).future;
  }

  /// Plays one whole sound and waits for its end.
  Future<void> play(Uint8List pcm, int rate) async {
    await begin(rate);
    add(pcm);
    finish();
    await drained();
  }

  /// Cuts the sound at once.
  Future<void> stop() async {
    _gen++;
    _clock.stop();
    final wasActive = _active;
    _active = false;
    _finishing = false;
    _complete();
    if (wasActive) {
      try {
        await _channel.invokeMethod<void>('stop');
      } catch (_) {}
    }
  }
}
