// Account: subscription plans and sign-in.
//
// Both are shown so families can see what is coming, but nothing here talks to
// a server yet: there is no login and no payment until Scol moves to its own
// hosting. Everything a child does stays saved on this phone.
import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/ui.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          backgroundColor: cream,
          foregroundColor: ink,
          title: const Text('Account', style: TextStyle(fontWeight: FontWeight.w900)),
          bottom: const TabBar(
            labelColor: violet,
            indicatorColor: violet,
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            tabs: [Tab(text: '⭐ Plans'), Tab(text: '🔑 Login')],
          ),
        ),
        body: const TabBarView(children: [_PlansTab(), _LoginTab()]),
      ),
    );
  }
}

class _Plan {
  const _Plan(this.emoji, this.name, this.tagline, this.features, this.color, {this.current = false});
  final String emoji;
  final String name;
  final String tagline;
  final List<String> features;
  final Color color;
  final bool current;
}

const _plans = [
  _Plan('🌱', 'Free', 'What you have today', [
    'Daily lessons with your AI tutor',
    'Live talk with the tutor, a few times a day',
    'Stars, streaks and the parents\' report',
  ], mint, current: true),
  _Plan('🚀', 'Scol Plus', 'For one child', [
    'Every class and subject as they arrive',
    'More Live talk time every day',
    'Detailed weekly report for parents',
    'Practice sheets and revision before exams',
  ], violet),
  _Plan('👨‍👩‍👧', 'Scol Family', 'For up to 3 children', [
    'Everything in Scol Plus',
    'A separate tutor and progress for each child',
    'One parent account for the whole family',
  ], coral),
];

class _PlansTab extends StatelessWidget {
  const _PlansTab();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const SoftCard(
            color: violetSoft,
            child: Text(
              'Plans are coming soon. Scol is free while we get ready, and nothing is charged.',
              style: TextStyle(fontSize: 16, height: 1.4, color: ink, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
          for (final p in _plans) ...[_planCard(p), const SizedBox(height: 14)],
        ]),
      ),
    );
  }

  Widget _planCard(_Plan p) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: p.current ? p.color : cloud, width: p.current ? 3 : 2),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(p.emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: darker(p.color, 0.1))),
                Text(p.tagline, style: const TextStyle(fontSize: 14, color: Color(0xFF6E6890))),
              ]),
            ),
            _badge(p.current ? 'Current' : 'Soon', p.current ? p.color : sun),
          ]),
          const SizedBox(height: 12),
          for (final f in p.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_circle_rounded, size: 20, color: p.color),
                const SizedBox(width: 8),
                Expanded(child: Text(f, style: const TextStyle(fontSize: 15, height: 1.3, color: ink))),
              ]),
            ),
          if (!p.current) ...[
            const SizedBox(height: 10),
            const Chunky(
              onTap: null,
              child: Text('Coming soon',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink)),
            ),
          ],
        ]),
      );

  Widget _badge(String text, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: darker(c, 0.15))),
      );
}

class _LoginTab extends StatelessWidget {
  const _LoginTab();

  @override
  Widget build(BuildContext context) {
    final name = appState.childName.trim();
    InputDecoration field(String label, IconData icon) => InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SoftCard(
            color: violetSoft,
            child: Text(
              'Login is coming soon. You don\'t need an account to use Scol: '
              '${name.isEmpty ? 'your child\'s' : '$name\'s'} lessons, stars and reports are saved on this phone.',
              style: const TextStyle(fontSize: 16, height: 1.4, color: ink, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 20),
          TextField(enabled: false, decoration: field('Parent\'s phone or email', Icons.person_rounded)),
          const SizedBox(height: 12),
          TextField(enabled: false, obscureText: true, decoration: field('Password', Icons.lock_rounded)),
          const SizedBox(height: 18),
          const Chunky(
            onTap: null,
            child: Text('Log in · coming soon',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
          ),
          const SizedBox(height: 14),
          const Text(
            'When login arrives you will be able to keep progress safe if the phone is lost, '
            'and use Scol on more than one device.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF6E6890)),
          ),
        ]),
      ),
    );
  }
}
