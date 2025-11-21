import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/exercisedb_api.dart';
import 'workout_detail_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _items = <ExerciseDbCard>[];
  final _scroll = ScrollController();
  bool _loading = false;
  bool _end = false;
  int _offset = 0;
  static const _limit = 12;

  @override
  void initState() {
    super.initState();
    _fetchMore();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_end || _loading) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      _fetchMore();
    }
  }

  Future<void> _fetchMore() async {
    setState(() => _loading = true);
    try {
      final batch = await ExerciseDbApi.fetchExercises(
        limit: _limit,
        offset: _offset,
      );
      if (batch.isEmpty) {
        setState(() => _end = true);
      } else {
        setState(() {
          _offset += batch.length;
          _items.addAll(batch);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur chargement: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _end = false;
      _offset = 0;
      _items.clear();
    });
    try {
      final batch = await ExerciseDbApi.fetchExercises(limit: _limit, offset: 0);
      setState(() {
        _offset = batch.length;
        _items.addAll(batch);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur refresh: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Scaffold(
      appBar: AppBar(title: const Text('Exercises feed'), centerTitle: true),
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: topPadding,
        child: ListView.separated(
          controller: _scroll,
          padding: const EdgeInsets.all(12),
          itemCount: _items.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index >= _items.length) {
              if (_end) return const _EndOfList();
              return _loading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : const SizedBox.shrink();
            }
            final ex = _items[index];
            final imageUrl = ex.gifUrl(resolution: 360); // 180 si plan BASIC

            return _ExerciseTile(
              title: ex.name,
              subtitle:
                  '${ex.bodyPart.toUpperCase()} • ${ex.target} • ${ex.equipment}',
              imageUrl: imageUrl,
              card: ex, // ⬅️ on passe la carte complète
            );
          },
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imageUrl;
  final ExerciseDbCard card;

  const _ExerciseTile({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.card,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WorkoutDetailScreen(card: card),
          ),
        );
      },
      child: Material(
        elevation: 1,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (ctx, _) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (ctx, _, __) => const Icon(Icons.broken_image),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.75),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EndOfList extends StatelessWidget {
  const _EndOfList();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Center(child: Text('— Fin de la liste —')),
    );
  }
}
