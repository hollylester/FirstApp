import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const LunarMoodApp());

class LunarMoodApp extends StatelessWidget {
  const LunarMoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFB8A8FF);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lunar Mood',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF17152B),
        ),
        scaffoldBackgroundColor: const Color(0xFF0B0A18),
        fontFamily: 'sans-serif',
        cardTheme: const CardThemeData(
          color: Color(0xFF17152B),
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

enum Mood {
  radiant('Radiant', 'Amazing', Icons.sentiment_very_satisfied_rounded,
      Color(0xFFFFD166)),
  calm(
      'Calm', 'Good', Icons.sentiment_satisfied_alt_rounded, Color(0xFF7BDFF2)),
  balanced(
      'Balanced', 'Okay', Icons.sentiment_neutral_rounded, Color(0xFFB8A8FF)),
  low('Low', 'Not great', Icons.sentiment_dissatisfied_rounded,
      Color(0xFF9FA8DA)),
  stormy('Stormy', 'Difficult', Icons.sentiment_very_dissatisfied_rounded,
      Color(0xFFEF8A9E));

  const Mood(this.label, this.subtitle, this.icon, this.color);
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class MoodEntry {
  const MoodEntry({required this.date, required this.mood, required this.note});
  final DateTime date;
  final Mood mood;
  final String note;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'mood': mood.name,
        'note': note,
      };

  factory MoodEntry.fromJson(Map<String, dynamic> json) => MoodEntry(
        date: DateTime.parse(json['date'] as String),
        mood: Mood.values.byName(json['mood'] as String),
        note: json['note'] as String? ?? '',
      );
}

class MoonPhase {
  const MoonPhase(this.name, this.emoji, this.progress, this.daysToFull);
  final String name;
  final String emoji;
  final double progress;
  final int daysToFull;

  static MoonPhase forDate(DateTime date) {
    // A known new moon provides a stable local approximation (29.53059 days).
    final utc = DateTime.utc(date.year, date.month, date.day, 12);
    final knownNewMoon = DateTime.utc(2000, 1, 6, 18, 14);
    const cycle = 29.530588853;
    final days = utc.difference(knownNewMoon).inMinutes / 1440;
    final age = ((days % cycle) + cycle) % cycle;
    final p = age / cycle;
    late String name;
    late String emoji;
    if (p < .0625 || p >= .9375) {
      name = 'New Moon';
      emoji = '🌑';
    } else if (p < .1875) {
      name = 'Waxing Crescent';
      emoji = '🌒';
    } else if (p < .3125) {
      name = 'First Quarter';
      emoji = '🌓';
    } else if (p < .4375) {
      name = 'Waxing Gibbous';
      emoji = '🌔';
    } else if (p < .5625) {
      name = 'Full Moon';
      emoji = '🌕';
    } else if (p < .6875) {
      name = 'Waning Gibbous';
      emoji = '🌖';
    } else if (p < .8125) {
      name = 'Last Quarter';
      emoji = '🌗';
    } else {
      name = 'Waning Crescent';
      emoji = '🌘';
    }
    final untilFull = ((cycle * .5 - age) % cycle + cycle) % cycle;
    return MoonPhase(name, emoji, p, untilFull.ceil());
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<MoodEntry> _entries = [];
  int _tab = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('mood_entries') ?? [];
    try {
      _entries
        ..clear()
        ..addAll(raw.map((item) => MoodEntry.fromJson(
              jsonDecode(item) as Map<String, dynamic>,
            )));
      _entries.sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      _entries.clear();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save(Mood mood, String note) async {
    final now = DateTime.now();
    _entries.removeWhere((e) => _sameDay(e.date, now));
    _entries.insert(0, MoodEntry(date: now, mood: mood, note: note.trim()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'mood_entries',
      _entries.map((e) => jsonEncode(e.toJson())).toList(),
    );
    if (mounted) setState(() {});
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  MoodEntry? get _today {
    for (final entry in _entries) {
      if (_sameDay(entry.date, DateTime.now())) return entry;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF171331), Color(0xFF0B0A18)],
            stops: [0, .55],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(
                  index: _tab,
                  children: [
                    _TodayPage(today: _today, onSaved: _save),
                    _HistoryPage(entries: _entries),
                    _InsightsPage(entries: _entries),
                  ],
                ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        backgroundColor: const Color(0xFF121024),
        indicatorColor: const Color(0xFF4D416F),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.nightlight_round), label: 'Today'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_rounded), label: 'History'),
          NavigationDestination(
              icon: Icon(Icons.auto_graph_rounded), label: 'Insights'),
        ],
      ),
    );
  }
}

class _TodayPage extends StatelessWidget {
  const _TodayPage({required this.today, required this.onSaved});
  final MoodEntry? today;
  final Future<void> Function(Mood, String) onSaved;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final phase = MoonPhase.forDate(now);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Text('LUNAR MOOD',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  letterSpacing: 2.5,
                  color: const Color(0xFFC8BDFF),
                  fontWeight: FontWeight.w700,
                )),
        const SizedBox(height: 6),
        Text(DateFormat('EEEE, MMMM d').format(now),
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 24),
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.white.withValues(alpha: .14),
                    Colors.transparent
                  ]),
                ),
                alignment: Alignment.center,
                child: Text(phase.emoji, style: const TextStyle(fontSize: 88)),
              ),
              const SizedBox(height: 12),
              Text(phase.name,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                  phase.daysToFull == 0
                      ? 'Full moon tonight'
                      : '${phase.daysToFull} days until the next full moon',
                  style: const TextStyle(color: Color(0xFFAAA4C5))),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        Text(today == null ? 'How are you feeling?' : 'Today’s reflection',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
            today == null
                ? 'Choose the mood that feels closest.'
                : 'You can update your check-in any time.',
            style: const TextStyle(color: Color(0xFFAAA4C5))),
        const SizedBox(height: 16),
        if (today != null)
          _TodayEntryCard(entry: today!)
        else
          _MoodPicker(onSaved: onSaved),
        if (today != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _showMoodSheet(context, onSaved, initial: today),
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Edit today’s check-in'),
          ),
        ],
      ],
    );
  }
}

class _MoodPicker extends StatelessWidget {
  const _MoodPicker({required this.onSaved});
  final Future<void> Function(Mood, String) onSaved;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: Mood.values
          .map((mood) => InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showMoodSheet(context, onSaved, selected: mood),
                child: Container(
                  width: (MediaQuery.sizeOf(context).width - 60) / 2,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: mood.color.withValues(alpha: .10),
                    border:
                        Border.all(color: mood.color.withValues(alpha: .35)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(children: [
                    Icon(mood.icon, color: mood.color, size: 30),
                    const SizedBox(width: 10),
                    Flexible(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(mood.label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(mood.subtitle,
                              style: const TextStyle(
                                  color: Color(0xFFAAA4C5), fontSize: 12)),
                        ])),
                  ]),
                ),
              ))
          .toList(),
    );
  }
}

Future<void> _showMoodSheet(
  BuildContext context,
  Future<void> Function(Mood, String) onSaved, {
  Mood? selected,
  MoodEntry? initial,
}) async {
  var mood = selected ?? initial?.mood ?? Mood.balanced;
  final controller = TextEditingController(text: initial?.note ?? '');
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF211D39),
    builder: (sheetContext) =>
        StatefulBuilder(builder: (context, setSheetState) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                  child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(9)))),
              const SizedBox(height: 22),
              Text('Your lunar check-in',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                    children: Mood.values
                        .map((item) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                selected: mood == item,
                                onSelected: (_) =>
                                    setSheetState(() => mood = item),
                                avatar: Icon(item.icon,
                                    color: item.color, size: 20),
                                label: Text(item.label),
                              ),
                            ))
                        .toList()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 4,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'A note for yourself (optional)',
                  hintText: 'What shaped your mood today?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  await onSaved(mood, controller.text);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                child: const Padding(
                    padding: EdgeInsets.all(14), child: Text('Save check-in')),
              ),
            ]),
      );
    }),
  );
  controller.dispose();
}

class _TodayEntryCard extends StatelessWidget {
  const _TodayEntryCard({required this.entry});
  final MoodEntry entry;

  @override
  Widget build(BuildContext context) => Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
                backgroundColor: entry.mood.color.withValues(alpha: .16),
                child: Icon(entry.mood.icon, color: entry.mood.color)),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(entry.mood.label,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  if (entry.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(entry.note,
                        style: const TextStyle(color: Color(0xFFD2CEE4)))
                  ],
                ])),
          ]),
        ),
      );
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({required this.entries});
  final List<MoodEntry> entries;

  @override
  Widget build(BuildContext context) => CustomScrollView(
        slivers: [
          const SliverAppBar.large(
              backgroundColor: Colors.transparent, title: Text('Moon journal')),
          if (entries.isEmpty)
            const SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'Your journal starts here',
                    message:
                        'Daily check-ins will appear alongside the moon phase.'))
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverList.builder(
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final phase = MoonPhase.forDate(entry.date);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: Text(phase.emoji,
                            style: const TextStyle(fontSize: 34)),
                        title: Text(entry.mood.label,
                            style: TextStyle(
                                color: entry.mood.color,
                                fontWeight: FontWeight.w700)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                              '${DateFormat('EEE, MMM d').format(entry.date)} • ${phase.name}${entry.note.isEmpty ? '' : '\n${entry.note}'}'),
                        ),
                        isThreeLine: entry.note.isNotEmpty,
                        trailing:
                            Icon(entry.mood.icon, color: entry.mood.color),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      );
}

class _InsightsPage extends StatelessWidget {
  const _InsightsPage({required this.entries});
  final List<MoodEntry> entries;

  @override
  Widget build(BuildContext context) {
    final counts = {for (final mood in Mood.values) mood: 0};
    for (final entry in entries) {
      counts[entry.mood] = counts[entry.mood]! + 1;
    }
    final maxCount = counts.values.fold<int>(1, math.max);
    final streak = _currentStreak(entries);
    return CustomScrollView(slivers: [
      const SliverAppBar.large(
          backgroundColor: Colors.transparent, title: Text('Your rhythm')),
      if (entries.isEmpty)
        const SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyState(
                icon: Icons.auto_graph_rounded,
                title: 'Patterns need a little time',
                message: 'Check in for a few days to reveal your mood rhythm.'))
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          sliver: SliverList.list(children: [
            Row(children: [
              Expanded(
                  child: _StatCard(
                      value: '${entries.length}', label: 'Check-ins')),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(value: '$streak', label: 'Day streak')),
            ]),
            const SizedBox(height: 24),
            Text('Mood balance',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    children: Mood.values.map((mood) {
                  final count = counts[mood]!;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      SizedBox(width: 82, child: Text(mood.label)),
                      Expanded(
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                  value: count / maxCount,
                                  minHeight: 9,
                                  backgroundColor: Colors.white10,
                                  color: mood.color))),
                      const SizedBox(width: 10),
                      SizedBox(width: 20, child: Text('$count')),
                    ]),
                  );
                }).toList()),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Mood data stays on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF89839E), fontSize: 12)),
          ]),
        ),
    ]);
  }

  static int _currentStreak(List<MoodEntry> entries) {
    if (entries.isEmpty) return 0;
    final days = entries
        .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
        .toSet();
    var cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    if (!days.contains(cursor))
      cursor = cursor.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text(value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFC8BDFF))),
            Text(label, style: const TextStyle(color: Color(0xFFAAA4C5))),
          ]),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
          child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: const Color(0xFF8E80D8)),
          const SizedBox(height: 18),
          Text(title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFAAA4C5))),
        ]),
      ));
}
