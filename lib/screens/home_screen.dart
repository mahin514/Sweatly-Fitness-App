import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'search_screen.dart';
import 'feed_screen.dart';
import 'library_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final List<Widget> _pages = const [
    _SimpleHomeTab(),
    SearchScreen(),
    FeedScreen(),
    LibraryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WillPopScope(
      onWillPop: () async {
        if (_index != 0) {
          setState(() => _index = 0);
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: SafeArea(child: IndexedStack(index: _index, children: _pages)),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavIcon(icon: Icons.home_filled,    selected: _index == 0, onTap: () => setState(() => _index = 0)),
                  _NavIcon(icon: Icons.search,         selected: _index == 1, onTap: () => setState(() => _index = 1)),
                  _NavIcon(icon: Icons.fitness_center, selected: _index == 2, onTap: () => setState(() => _index = 2)),
                  _NavIcon(icon: Icons.menu_book,      selected: _index == 3, onTap: () => setState(() => _index = 3)),
                  _NavIcon(icon: Icons.settings,       selected: _index == 4, onTap: () => setState(() => _index = 4)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _NavIcon({required this.icon, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? theme.colorScheme.primary : theme.iconTheme.color;
    return IconButton(onPressed: onTap, icon: Icon(icon, color: color), splashRadius: 24);
  }
}

/// =====================
/// HOME (onglet 0)
/// =====================
class _SimpleHomeTab extends StatefulWidget {
  const _SimpleHomeTab();

  @override
  State<_SimpleHomeTab> createState() => _SimpleHomeTabState();
}

class _SimpleHomeTabState extends State<_SimpleHomeTab> {
  final user = FirebaseAuth.instance.currentUser;

  int _streakDays = 0;                     // démarre à 0
  String? _lastActiveKey;                  // 'YYYY-MM-DD' du dernier "start workout"
  DateTime _selectedDate = _today();       // jour sélectionné
  Map<String, String> _notes = {};         // 'YYYY-MM-DD' -> note

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _prefsSub;

  // ---------- Helpers dates ----------
  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ---------- Référence Firestore ----------
  DocumentReference<Map<String, dynamic>>? get _prefsDoc {
    final uid = user?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('prefs'); // users/{uid}/meta/prefs
  }

  // ---------- Cycle de vie ----------
  @override
  void initState() {
    super.initState();
    _loadFromFirestore(); // 1) chargement initial
    // 2) écoute live (si connecté)
    final ref = _prefsDoc;
    if (ref != null) {
      _prefsSub = ref.snapshots().listen((snap) {
        final data = snap.data() ?? {};
        setState(() {
          _streakDays = (data['streakDays'] as int?) ?? 0;
          _lastActiveKey = data['lastActiveKey'] as String?;
          final notes = (data['notes'] as Map?) ?? {};
          _notes = notes.map((k, v) => MapEntry(k.toString(), v.toString()));
        });
      });
    }
  }

  @override
  void dispose() {
    _prefsSub?.cancel();
    super.dispose();
  }

  // ---------- Firestore I/O ----------
  Future<void> _loadFromFirestore() async {
    final ref = _prefsDoc;
    if (ref == null) return;
    final snap = await ref.get();
    final data = snap.data() ?? {};
    setState(() {
      _streakDays = (data['streakDays'] as int?) ?? 0;
      _lastActiveKey = data['lastActiveKey'] as String?;
      final notes = (data['notes'] as Map?) ?? {};
      _notes = notes.map((k, v) => MapEntry(k.toString(), v.toString()));
    });
  }

  Future<void> _saveNote(DateTime day, String? note) async {
    final ref = _prefsDoc;
    if (ref == null) return;
    final key = _keyFor(day);

    if (note == null || note.trim().isEmpty) {
      await ref.set({'notes': {key: FieldValue.delete()}}, SetOptions(merge: true));
      setState(() {
        _notes.remove(key);
        _selectedDate = day;
      });
    } else {
      await ref.set({'notes': {key: note.trim()}}, SetOptions(merge: true));
      setState(() {
        _notes[key] = note.trim();
        _selectedDate = day;
      });
    }
  }

  // Démarrer un workout => incrémente le streak (transaction Firestore)
  Future<void> _onStartWorkout({String? label}) async {
    final ref = _prefsDoc;
    if (ref == null) {
      _toast('Connecte-toi pour suivre le streak.');
      return;
    }

    final todayKey = _keyFor(_today());
    final yesterdayKey = _keyFor(DateTime.now().subtract(const Duration(days: 1)));

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? {};
      int streak = (data['streakDays'] as int?) ?? 0;
      final last = (data['lastActiveKey'] as String?) ?? '';

      if (last == todayKey) {
        // déjà compté aujourd'hui -> pas d'incrément
      } else if (last == yesterdayKey) {
        streak += 1;
      } else {
        streak = 1;
      }

      tx.set(ref, {
        'streakDays': streak,
        'lastActiveKey': todayKey,
      }, SetOptions(merge: true));

      // miroir UI
      _streakDays = streak;
      _lastActiveKey = todayKey;
    });

    if (mounted) {
      setState(() {});
      _toast('Streak: $_streakDays • ${label ?? "Workout"} démarré !');
    }
  }

  // ---------- UI ----------
  Future<void> _editNoteFor(DateTime day) async {
    final k = _keyFor(day);
    final existing = _notes[k] ?? '';
    final controller = TextEditingController(text: existing);

    final choiceLabels = ['Cardio', 'Full body', 'Muscu', 'Yoga', 'Repos'];
    String? selectedQuick;

    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final inset = MediaQuery.of(ctx).viewInsets;
        return Padding(
          padding: EdgeInsets.only(bottom: inset.bottom),
          child: StatefulBuilder(
            builder: (ctx, setModal) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 10),
                  Text('Planifier mon workout', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(k, style: Theme.of(ctx).textTheme.labelMedium),
                  const SizedBox(height: 12),

                  Align(alignment: Alignment.centerLeft, child: Text('Idées rapides', style: Theme.of(ctx).textTheme.labelMedium)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in choiceLabels)
                        ChoiceChip(
                          label: Text(t),
                          selected: selectedQuick == t,
                          onSelected: (_) {
                            setModal(() {
                              selectedQuick = t;
                              controller.text = t;
                            });
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Note',
                      hintText: 'Ex.: Cardio 20 min, Haut du corps, etc.',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          controller.clear();
                          Navigator.pop(ctx, true); // true => sauvegarder (vide = supprimer)
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Supprimer'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(ctx, true),
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('Enregistrer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (res == true) {
      final v = controller.text.trim();
      await _saveNote(day, v.isEmpty ? null : v); // <<< ÉCRITURE FIRESTORE
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bonjour';
    if (hour < 18) return 'Bon après-midi';
    return 'Bonsoir';
  }

  String _displayNameOrFallback(User? u) {
    final dn = u?.displayName;
    if (dn != null && dn.trim().isNotEmpty) return dn.trim();
    final email = u?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'athlète';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedKey = _keyFor(_selectedDate);
    final selectedNote = _notes[selectedKey];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            // Salutation + streak
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()}, ${_displayNameOrFallback(user)}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
                _StreakPill(days: _streakDays),
              ],
            ),

            const SizedBox(height: 18),

            // Objectif du jour
            _DailyGoalCard(
              title: 'Objectif du jour',
              subtitle: '20 min Full Body léger',
              progress: _progressForToday(),
              onStart: () => _onStartWorkout(label: 'Objectif du jour'),
            ),

            const SizedBox(height: 20),

            // Mini calendrier + planification
            const _SectionTitle('Calendrier'),
            const SizedBox(height: 10),
            _MiniMonthCalendar(
              noteKeys: _notes.keys.toSet(),
              onDayTap: (day) async {
                setState(() => _selectedDate = day);
                await _editNoteFor(day);
              },
              onDayLongPress: (day) {
                setState(() => _selectedDate = day);
              },
            ),
            const SizedBox(height: 10),
            _SelectedDayNote(
              date: _selectedDate,
              note: selectedNote,
              onPlan: () => _editNoteFor(_selectedDate),
            ),

            const SizedBox(height: 22),

            // Actions rapides
            const _SectionTitle('Commencer vite'),
            const SizedBox(height: 10),
            Row(
              children: [
                _QuickAction(icon: Icons.flash_on_rounded, label: 'Full Body 20’', onTap: () => _onStartWorkout(label: 'Full Body')),
                const SizedBox(width: 10),
                _QuickAction(icon: Icons.directions_run_rounded, label: 'Cardio', onTap: () => _onStartWorkout(label: 'Cardio')),
                const SizedBox(width: 10),
                _QuickAction(icon: Icons.self_improvement_rounded, label: 'Étirements', onTap: () => _onStartWorkout(label: 'Étirements')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  double _progressForToday() {
    final todayKey = _keyFor(_today());
    if (_lastActiveKey == todayKey) return 1.0;
    return 0.35;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// Carte “Objectif du jour”
class _DailyGoalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final VoidCallback onStart;
  const _DailyGoalCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withOpacity(.14),
            theme.colorScheme.secondary.withOpacity(.10),
          ],
        ),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.primary.withOpacity(.15),
            ),
            child: const Icon(Icons.bolt_rounded, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0, 1),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(onPressed: onStart, child: const Text('Commencer')),
        ],
      ),
    );
  }
}

/// Pastille de streak (“X streak”)
class _StreakPill extends StatelessWidget {
  final int days;
  const _StreakPill({required this.days});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department_rounded, size: 18),
          const SizedBox(width: 6),
          Text('$days', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          Text('streak', style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// Section title
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -.2,
      ),
    );
  }
}

/// Boutons rapides
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(icon),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Affiche la note du jour sélectionné + bouton planifier
class _SelectedDayNote extends StatelessWidget {
  final DateTime date;
  final String? note;
  final VoidCallback onPlan;

  const _SelectedDayNote({
    required this.date,
    required this.note,
    required this.onPlan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(key, style: theme.textTheme.labelMedium),
                const SizedBox(height: 4),
                Text(
                  note == null || note!.isEmpty ? 'Aucune note planifiée.' : note!,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: onPlan,
            icon: const Icon(Icons.edit_calendar_rounded),
            label: const Text('Planifier'),
          )
        ],
      ),
    );
  }
}

/// Mini calendrier du mois courant (sans dépendance)
class _MiniMonthCalendar extends StatelessWidget {
  final void Function(DateTime day)? onDayTap;
  final void Function(DateTime day)? onDayLongPress;
  final Set<String> noteKeys;

  const _MiniMonthCalendar({
    this.onDayTap,
    this.onDayLongPress,
    this.noteKeys = const {},
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final firstWeekday = firstDayOfMonth.weekday; // 1=Mon ... 7=Sun
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    // on veut commencer la grille le lundi (col=0)
    final leadingEmpty = (firstWeekday + 6) % 7; // transforme lundi=0, dim=6

    final totalCells = leadingEmpty + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          // En-tête mois/année + mini légende
          Row(
            children: [
              Text(
                _monthName(now.month) + ' ${now.year}',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              _LegendDot(color: theme.colorScheme.primary, label: 'Aujourd’hui'),
              const SizedBox(width: 10),
              _LegendDot(color: theme.colorScheme.tertiary, label: 'Avec note'),
            ],
          ),
          const SizedBox(height: 8),

          // Jours de la semaine
          Row(
            children: const [
              _Dow('L'), _Dow('M'), _Dow('M'), _Dow('J'), _Dow('V'), _Dow('S'), _Dow('D'),
            ],
          ),
          const SizedBox(height: 8),

          // Grille
          for (int r = 0; r < rows; r++)
            Row(
              children: [
                for (int c = 0; c < 7; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: _CalendarCell(
                        dayNumber: _cellDayNumber(r, c, leadingEmpty, daysInMonth),
                        isToday: _isTodayCell(now, r, c, leadingEmpty),
                        hasNote: _hasNoteFor(now, r, c, leadingEmpty, noteKeys),
                        onTap: (date) => onDayTap?.call(date),
                        onLongPress: (date) => onDayLongPress?.call(date),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static int? _cellDayNumber(int r, int c, int leadingEmpty, int dim) {
    final idx = r * 7 + c;
    final dn = idx - leadingEmpty + 1;
    if (dn < 1 || dn > dim) return null;
    return dn;
  }

  static bool _isTodayCell(DateTime now, int r, int c, int leadingEmpty) {
    final idx = r * 7 + c;
    final dn = idx - leadingEmpty + 1;
    return (dn == now.day);
  }

  static bool _hasNoteFor(DateTime now, int r, int c, int leadingEmpty, Set<String> noteKeys) {
    final idx = r * 7 + c;
    final dn = idx - leadingEmpty + 1;
    if (dn < 1 || dn > DateTime(now.year, now.month + 1, 0).day) return false;
    final key = '${now.year}-${now.month.toString().padLeft(2, '0')}-${dn.toString().padLeft(2, '0')}';
    return noteKeys.contains(key);
  }

  static String _monthName(int m) {
    const fr = [
      '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    return fr[m];
  }
}

class _Dow extends StatelessWidget {
  final String t;
  const _Dow(this.t);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Center(
        child: Text(
          t,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  final int? dayNumber;
  final bool isToday;
  final bool hasNote;
  final void Function(DateTime date) onTap;
  final void Function(DateTime date) onLongPress;

  const _CalendarCell({
    required this.dayNumber,
    required this.isToday,
    required this.hasNote,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (dayNumber == null) {
      return const SizedBox(height: 40);
    }
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, dayNumber!);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onTap(date),
      onLongPress: () => onLongPress(date),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isToday ? theme.colorScheme.primary.withOpacity(.14) : null,
          border: Border.all(
            color: isToday ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
          ),
        ),
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$dayNumber',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isToday ? theme.colorScheme.primary : null,
              ),
            ),
            if (hasNote)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.tertiary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}
