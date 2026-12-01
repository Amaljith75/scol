// Preview mode for the Scol Console's phone simulation: the real app, in a browser,
// showing lessons that are not published yet. Only on the web, and only when the page
// address asks for it, e.g.
//   /phone/index.html?bundle=/api/preview/abc123&lesson=evs-05-01&lang=ml&tutor=tiko
// The lessons come from that address instead of the published ones, the parent set-up
// is skipped, and the lesson opens straight away. Phones never use any of this.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'content.dart';
import 'screens/classroom.dart';
import 'state.dart';
import 'widgets/ui.dart';

class PreviewRequest {
  PreviewRequest({required this.bundleUrl, this.lessonId = '', this.lang = 'en', this.tutorId = ''});

  final String bundleUrl;
  final String lessonId;
  final String lang;
  final String tutorId;

  static PreviewRequest? fromUri(Uri u) {
    final b = u.queryParameters['bundle'] ?? '';
    if (b.isEmpty) return null;
    return PreviewRequest(
      bundleUrl: b,
      lessonId: u.queryParameters['lesson'] ?? '',
      lang: u.queryParameters['lang'] == 'ml' ? 'ml' : 'en',
      tutorId: u.queryParameters['tutor'] ?? '',
    );
  }
}

/// Set when the app runs as the console's phone preview.
final PreviewRequest? previewRequest = kIsWeb ? PreviewRequest.fromUri(Uri.base) : null;

/// Where a lesson is: its subject (with board and class), or null.
({Subject subject, Lesson lesson, String board, int classNumber})? findLesson(Bundle b, String id) {
  for (final board in b.boards) {
    for (final cls in board.classes) {
      for (final s in cls.subjects) {
        for (final l in s.lessons) {
          if (l.id == id) return (subject: s, lesson: l, board: board.id, classNumber: cls.number);
        }
      }
    }
  }
  return null;
}

/// Loads the draft lessons and sets the app up as a child would have it, without the parent set-up.
Future<void> startPreview(PreviewRequest p) async {
  try {
    final res = await http.get(Uri.base.resolve(p.bundleUrl)).timeout(const Duration(seconds: 20));
    if (res.statusCode == 200) contentStore.useBundle(Bundle.parse(utf8.decode(res.bodyBytes)));
  } catch (_) {}
  final b = contentStore.bundle;
  final found = findLesson(b, p.lessonId);
  appState
    ..onboarded = true
    ..childName = appState.childName.isEmpty ? 'Amal' : appState.childName
    ..lang = p.lang
    ..voiceOn = true;
  if (p.tutorId.isNotEmpty) appState.tutorId = p.tutorId;
  if (found != null) {
    appState
      ..boardId = found.board
      ..classNumber = found.classNumber
      ..subjectKeys = [];
  } else if (b.boards.isNotEmpty && appState.boardId.isEmpty) {
    appState.boardId = b.boards.first.id;
  }
}

/// The first screen in preview mode: opens the asked-for lesson at once, and lets the reviewer open it again.
class PreviewStart extends StatefulWidget {
  const PreviewStart({super.key, required this.request, required this.home});
  final PreviewRequest request;
  final Widget home;

  @override
  State<PreviewStart> createState() => _PreviewStartState();
}

class _PreviewStartState extends State<PreviewStart> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  void _open() {
    final found = findLesson(contentStore.bundle, widget.request.lessonId);
    if (found == null || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClassroomScreen(subject: found.subject, lesson: found.lesson)));
  }

  @override
  Widget build(BuildContext context) {
    final found = findLesson(contentStore.bundle, widget.request.lessonId);
    if (found == null) return widget.home; // no lesson asked for: the normal home screen, with the draft lessons
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(pick(found.lesson.title, appState.mainLang),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
            const SizedBox(height: 8),
            const Text('Preview of a lesson that is not published yet.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B6F80))),
            const SizedBox(height: 20),
            Chunky(color: indigo, onTap: _open, child: const Text('Open the lesson again  ▶')),
          ]),
        ),
      ),
    );
  }
}
