import 'package:flutter/material.dart';

import 'package:afl_3/features/achievements/domain/achievement.dart';
import 'package:afl_3/features/achievements/ui/achievement_view_model.dart';

/// UI-06 — enam pencapaian: terkunci atau terbuka beserta jam terbukanya.
class AchievementScreen extends StatelessWidget {
  const AchievementScreen({super.key, required this.viewModel});

  final AchievementViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final items = viewModel.achievements;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) =>
                _AchievementCard(achievement: items[index]),
          );
        },
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.isUnlocked;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        isThreeLine: true,
        leading: CircleAvatar(
          backgroundColor:
              unlocked ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          child: Icon(unlocked ? Icons.emoji_events : Icons.lock_outline),
        ),
        title: Text(achievement.name),
        subtitle: Text(
          '${achievement.description}\nHadiah: +${achievement.reward} koin',
        ),
        trailing: Text(
          unlocked ? 'Terbuka\nJam ${achievement.unlockedAtHour}' : 'Terkunci',
          textAlign: TextAlign.end,
        ),
      ),
    );
  }
}