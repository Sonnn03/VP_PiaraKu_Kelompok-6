import 'dart:async';

import 'package:flutter/material.dart';

import 'package:afl_3/features/achievements/domain/achievement.dart';
import 'package:afl_3/features/achievements/ui/achievement_view_model.dart';

/// UI-07 banner pencapaian di layar mana pun yang sedang terbuka.
///
class AchievementBannerHost extends StatefulWidget {
  const AchievementBannerHost({
    super.key,
    required this.viewModel,
    required this.child,
    this.displayDuration = const Duration(seconds: 4),
  });

  final AchievementViewModel viewModel;
  final Widget child;
  final Duration displayDuration;

  @override
  State<AchievementBannerHost> createState() => _AchievementBannerHostState();
}

class _AchievementBannerHostState extends State<AchievementBannerHost> {
  Timer? _timer;
  AchievementId? _scheduledFor;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_scheduleDismiss);
    _scheduleDismiss();
  }

  @override
  void didUpdateWidget(covariant AchievementBannerHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_scheduleDismiss);
      widget.viewModel.addListener(_scheduleDismiss);
      _scheduleDismiss();
    }
  }

  // Menutup banner otomatis setelah beberapa detik, lalu menampilkan banner
  // berikutnya di antrian (bila ada).
  void _scheduleDismiss() {
    final banner = widget.viewModel.currentBanner;
    if (banner == null) {
      _timer?.cancel();
      _timer = null;
      _scheduledFor = null;
      return;
    }
    if (_scheduledFor == banner.id) return;
    _scheduledFor = banner.id;
    _timer?.cancel();
    _timer = Timer(widget.displayDuration, widget.viewModel.dismissBanner);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.viewModel.removeListener(_scheduleDismiss);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final banner = widget.viewModel.currentBanner;
            if (banner == null) return const SizedBox.shrink();
            // Align (bukan Positioned): ListenableBuilder berada di antara
            // Stack dan widget ini, sehingga Positioned tidak boleh dipakai.
            return Align(
              alignment: Alignment.topCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _BannerCard(
                    achievement: banner,
                    onClose: widget.viewModel.dismissBanner,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.achievement, required this.onClose});

  final Achievement achievement;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(12),
      color: scheme.primaryContainer,
      child: ListTile(
        leading: Icon(Icons.emoji_events, color: scheme.onPrimaryContainer),
        title: Text(
          'Pencapaian terbuka: ${achievement.name}',
          style: TextStyle(color: scheme.onPrimaryContainer),
        ),
        subtitle: Text(
          '+${achievement.reward} koin',
          style: TextStyle(color: scheme.onPrimaryContainer),
        ),
        trailing: IconButton(
          icon: Icon(Icons.close, color: scheme.onPrimaryContainer),
          onPressed: onClose,
        ),
      ),
    );
  }
}