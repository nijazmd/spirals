import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/practice_session.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../../queue/widgets/section_action_sheet.dart';
import '../widgets/session_log_sheet.dart';

class StudioView extends StatelessWidget {
  const StudioView({super.key, required this.store});

  final SpiralsStore store;

  Future<void> _showSectionPicker(BuildContext context) {
    final candidates = [
      ...store.learningQueue,
      ...store.repertoireSections,
    ];

    return showGlassBottomSheet(
      context: context,
      builder: (ctx) => ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        itemCount: candidates.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) {
          final sec = candidates[i];
          final song = store.songById(sec.songId);
          if (song == null) return const SizedBox.shrink();
          final selected = store.activeStudioSection?.id == sec.id;
          return GlassCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            borderColor: selected
                ? SpiralsColors.accent.withValues(alpha: 0.5)
                : SpiralsColors.hairline,
            onTap: () {
              store.selectStudioSection(sec.id);
              Navigator.pop(ctx);
            },
            child: Row(
              children: [
                Icon(
                  sec.role.icon,
                  size: 16,
                  color: sec.status.tint,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      Text(
                        '${song.bandName} · ${sec.title}',
                        style: Theme.of(ctx).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                TintedChip(
                  label: sec.status.label,
                  tint: sec.status.tint,
                  compact: true,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _editCountdown(BuildContext context) async {
    if (store.isTimerRunning || store.timerMode != TimerMode.countDown) return;
    final secs = await showCountdownEditDialog(
      context: context,
      initialSeconds: store.countdownTargetSeconds,
    );
    if (secs != null) {
      store.setCountdownSeconds(secs);
    }
  }

  Future<void> _editCurrentBpm(
    BuildContext context,
    SongSection section,
    Song song,
  ) async {
    final start = section.startingBpm ?? (song.originalBpm * 0.65).round();
    final cur = section.currentBpm ?? start;
    final next = await showTempoInputDialog(
      context: context,
      initialBpm: cur,
      maxBpm: song.originalBpm,
    );
    if (next != null) {
      await store.updateCurrentBpm(section: section, currentBpm: next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final section = store.activeStudioSection;
        final song = section != null ? store.songById(section.songId) : null;

        if (section == null || song == null) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 128),
              child: MinimalEmptyState(
                icon: CupertinoIcons.timer,
                title: 'Queue a song section to start',
                actionLabel: 'Go to Queue',
                onAction: () => context.go('/queue'),
              ),
            ),
          );
        }

        final isRep = section.status == SectionStatus.completed;
        final modeAccent = isRep ? SpiralsColors.sage : SpiralsColors.accent;
        final isCountdown = store.timerMode == TimerMode.countDown;
        final ringProgress = isCountdown
            ? (store.countdownTargetSeconds > 0
                ? (store.displayTimerSeconds / store.countdownTargetSeconds)
                : 0.0)
            : ((store.elapsedSeconds % 60) / 60.0);

        final startBpm = section.startingBpm ?? (song.originalBpm * 0.65).round();
        final curBpm = section.currentBpm ?? startBpm;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 128),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EyebrowLabel(
                          isRep ? 'Repertoire Practice' : 'Learning Studio',
                          color: modeAccent,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Studio',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        HairlineIconButton(
                          icon: CupertinoIcons.slider_horizontal_3,
                          tooltip: 'Options',
                          onTap: () => showSectionActionSheet(
                            context: context,
                            store: store,
                            section: section,
                            song: song,
                          ),
                        ),
                        const SizedBox(width: 8),
                        HairlineIconButton(
                          icon: CupertinoIcons.chevron_up_chevron_down,
                          tooltip: 'Switch Section',
                          onTap: () => _showSectionPicker(context),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ActiveTrackBanner(
                  song: song,
                  section: section,
                  accent: modeAccent,
                  onOpenSong: () =>
                      context.push('/library/song/${song.id}'),
                ),
                const SizedBox(height: 22),
                // Timer Mode Toggle
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: SpiralsColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: SpiralsColors.hairline,
                        width: 0.6,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ModePill(
                          label: 'Up',
                          icon: CupertinoIcons.arrow_up,
                          selected: !isCountdown,
                          onTap: () => store.setTimerMode(TimerMode.countUp),
                        ),
                        _ModePill(
                          label: 'Down',
                          icon: CupertinoIcons.arrow_down,
                          selected: isCountdown,
                          onTap: () => store.setTimerMode(TimerMode.countDown),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isCountdown) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final mins in const [10, 15, 25, 40])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: TintedChip(
                            label: '${mins}m',
                            tint: modeAccent,
                            compact: true,
                            selected: store.countdownTargetSeconds == mins * 60,
                            onTap: () => store.setCountdownSeconds(mins * 60),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Center(
                  child: HairlineProgressRing(
                    progress: ringProgress,
                    size: 230,
                    strokeWidth: 2.2,
                    color: modeAccent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: isCountdown && !store.isTimerRunning
                              ? () => _editCountdown(context)
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatClock(store.displayTimerSeconds),
                                style: SpiralsTheme.monoMetric(
                                  size: 46,
                                  weight: FontWeight.w300,
                                  letterSpacing: 2,
                                ),
                              ),
                              if (isCountdown && !store.isTimerRunning) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  CupertinoIcons.pencil,
                                  size: 13,
                                  color: modeAccent.withValues(alpha: 0.75),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        TintedChip(
                          label: isRep ? 'Practice' : 'Learning',
                          tint: modeAccent,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    HairlineIconButton(
                      icon: CupertinoIcons.refresh,
                      tooltip: 'Reset',
                      size: 48,
                      onTap: store.resetTimer,
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 52,
                      width: 144,
                      child: FilledButton.icon(
                        onPressed: store.toggleTimer,
                        icon: Icon(
                          store.isTimerRunning
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          size: 18,
                        ),
                        label: Text(
                          store.isTimerRunning ? 'Pause' : 'Start',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: modeAccent,
                          foregroundColor: SpiralsColors.canvas,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    HairlineIconButton(
                      icon: CupertinoIcons.check_mark,
                      tint: SpiralsColors.sage,
                      tooltip: 'Finish & Log',
                      size: 48,
                      onTap: () {
                        final loggedSeconds = store.elapsedSeconds;
                        if (store.isTimerRunning) store.pauseTimer();
                        showSessionLogSheet(
                          context: context,
                          store: store,
                          section: section,
                          song: song,
                          durationSeconds: loggedSeconds,
                          timerMode: store.timerMode,
                          targetSeconds: isCountdown
                              ? store.countdownTargetSeconds
                              : null,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                GlassCard(
                  radius: 18,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EyebrowLabel(
                        'Tempo',
                        trailing: Text(
                          'Learn ${formatCompactDuration(section.learningSeconds)} · Practice ${formatCompactDuration(section.practiceSeconds)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: SpiralsColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TempoLinearBar(
                        startBpm: startBpm,
                        currentBpm: curBpm,
                        originalBpm: song.originalBpm,
                        milestones: section.milestones,
                        color: modeAccent,
                        onTapCurrent: isRep
                            ? null
                            : () => _editCurrentBpm(context, section, song),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActiveTrackBanner extends StatelessWidget {
  const _ActiveTrackBanner({
    required this.song,
    required this.section,
    required this.accent,
    required this.onOpenSong,
  });

  final Song song;
  final SongSection section;
  final Color accent;
  final VoidCallback onOpenSong;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: onOpenSong,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${song.bandName} · ${section.title}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TintedChip(
                      label: section.playerName ?? section.displayRole,
                      icon: section.role.icon,
                      tint: section.role.tint,
                      compact: true,
                    ),
                    TintedChip(
                      label: song.tuning,
                      tint: SpiralsColors.slateBlue,
                      compact: true,
                    ),
                    TintedChip(
                      label: song.timeSignature,
                      tint: accent,
                      compact: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 14,
            color: SpiralsColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? SpiralsColors.surfaceInteractive
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 12,
              color: selected
                  ? SpiralsColors.accent
                  : SpiralsColors.textMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: selected
                    ? SpiralsColors.textPrimary
                    : SpiralsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
