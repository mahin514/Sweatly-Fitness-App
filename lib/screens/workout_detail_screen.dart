import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/exercisedb_api.dart';

class WorkoutDetailScreen extends StatelessWidget {
  final ExerciseDbCard card;
  const WorkoutDetailScreen({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(card.name)),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: CachedNetworkImage(
              imageUrl: card.gifUrl(resolution: 360),
              fit: BoxFit.cover,
              placeholder: (ctx, _) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (ctx, _, __) => const Icon(Icons.broken_image),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Partie du corps : ${card.bodyPart}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text('Cible : ${card.target}'),
                Text('Équipement : ${card.equipment}'),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Démarrage du workout…')),
                    );
                  },
                  icon: const Icon(Icons.fitness_center),
                  label: const Text('Démarrer'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
