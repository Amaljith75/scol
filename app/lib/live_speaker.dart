// The tutor's voice through Gemini Live: one live session speaks every line
// (lessons, greetings, praise, the parents' report) in the character's own Gemini
// voice, the way the Scol by Google app's tutor talks. No sound files are made,
// so there are no bursts of requests and no per-line quota. The session has no
// microphone; the Live button in a lesson opens a separate two-way talk.
// When a live session cannot be had (no internet, a limit), lines already kept on
// the phone are played by [fallback], and anything else is shown as text.
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'content.dart';
import 'live.dart';
import 'voice.dart';

class LiveSpeaker implements Speaker {
  LiveSpeaker({required this.fallback, required this.server, this.childName});

  /// Plays lines already kept on the phone when there is no live session.
  final Speaker fallback;
  final Map<String, dynamic> Function() server;
  final String Function()? childName;

  final ValueNotifier<bool> _speaking = ValueNotifier(false);
  final ValueNotifier<double> _mouth = ValueNotifier(0);
  final ValueNotifier<double> _progress = ValueNotifier(0);

  LiveTalk? _talk;
  String _key = '';
  Future<bool>? _opening;
  Timer? _idle;
  int _gen = 0;
  DateTime _restUntil = DateTime(0); // after a failed start, the fallback speaks for a while
  bool _paused = false; // a two-way talk has the stage

  @override
  ValueListenable<bool> get speaking => _speaking;
  @override
  ValueListenable<double> get mouth => _mouth;
  @override
  ValueListenable<double> get progress => _progress;

  /// A two-way live talk (with the microphone) is starting: close this one so the two never overlap.
  void pause() {
    _paused = true;
    stop();
    _close();
  }

  void resume() => _paused = false;

  void _close() {
    _idle?.cancel();
    final t = _talk;
    _talk = null;
    _key = '';
    _opening = null;
    if (t != null) {
      t.speaking.removeListener(_copy);
      t.mouth.removeListener(_copy);
      t.said.removeListener(_copy);
      unawaited(t.end().whenComplete(t.dispose));
    }
  }

  void _copy() {
    final t = _talk;
    if (t == null) return;
    _mouth.value = t.mouth.value;
    _progress.value = t.said.value;
  }

  /// The live session for this tutor and language, opened if needed. Null if none can be had now.
  Future<LiveTalk?> _session(String lang, TutorCharacter tutor) async {
    if (_paused || DateTime.now().isBefore(_restUntil)) return null;
    final key = '${tutor.id}|$lang|${voiceTone()}';
    final current = _talk;
    if (current != null && _key == key && current.isLive) return current;
    if (_key != key || current == null || !current.isLive) {
      _close();
      _key = key;
      final talk = LiveTalk(
        server: server(),
        tutor: tutor,
        lang: lang,
        tone: voiceTone(),
        childName: childName?.call() ?? '',
        lessonMode: true,
        listen: false,
      );
      _talk = talk;
      _opening = talk.start().then((ok) {
        if (!ok) {
          voiceStatus.value = 'Gemini Live voice: ${talk.problem}';
          _restUntil = DateTime.now().add(const Duration(minutes: 2));
          if (identical(_talk, talk)) {
            _talk = null;
            _key = '';
          }
          talk.dispose();
          return false;
        }
        voiceStatus.value = '';
        talk.speaking.addListener(_copy);
        talk.mouth.addListener(_copy);
        talk.said.addListener(_copy);
        return true;
      });
    }
    final ok = await (_opening ?? Future.value(false));
    return ok && identical(_talk?.state, LiveState.live) ? _talk : null;
  }

  @override
  Future<void> say(List<String> parts, String lang, TutorCharacter tutor, {bool natural = false}) async {
    final token = ++_gen;
    final line = parts.where((p) => p.trim().isNotEmpty).join(' ').trim();
    fallback.stop();
    if (line.isEmpty) return;
    _idle?.cancel();
    _progress.value = 0;
    _speaking.value = true;
    try {
      final talk = await _session(lang, tutor);
      if (token != _gen) return;
      if (talk == null) {
        await fallback.say(parts, lang, tutor, natural: natural);
        return;
      }
      await talk.teach(line).timeout(const Duration(seconds: 90), onTimeout: () {});
    } finally {
      if (token == _gen) {
        _speaking.value = false;
        _mouth.value = 0;
        _progress.value = 1;
        // Close the session after a quiet while, so it is not held open for nothing.
        _idle = Timer(const Duration(minutes: 3), _close);
      }
    }
  }

  /// Lines are spoken live, so nothing is made ahead.
  @override
  void prefetch(Iterable<String> texts, String lang, TutorCharacter tutor) {}

  /// Opens the live session early (when a screen opens), so the first line starts at once.
  void warm(String lang, TutorCharacter tutor) => unawaited(_session(lang, tutor));

  Object? _owner;

  /// A lesson opens: it gets a fresh live session of its own, so nothing from the lesson before (its
  /// last words, or the tutor's memory of it) can be heard in this one.
  void claim(Object owner, String lang, TutorCharacter tutor) {
    stop();
    _close();
    _owner = owner;
    warm(lang, tutor);
  }

  /// The lesson closes: the tutor stops at once and its session ends, unless the next lesson has
  /// already claimed the voice.
  void release(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    stop();
    _close();
  }

  @override
  void stop() {
    _gen++;
    _talk?.hush();
    fallback.stop();
    _speaking.value = false;
    _mouth.value = 0;
  }
}
