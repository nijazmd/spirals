import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../library/widgets/song_editor_sheet.dart';
import '../widgets/section_action_sheet.dart';

class QueueView extends StatelessWidget {
  const QueueView({super.key, required this.store});

  final SpiralsStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final queue = store.learningQueue;
        final paused = store.pausedSections;
        final repertoire = store.repertoireSections;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              sliver: SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const EyebrowLabel('Learning Queue'),
                              const SizedBox(height: 4),
                              Text(
                                'Spirals',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(letterSpacing: 0.8),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              HairlineIconButton(
                                icon: CupertinoIcons.add,
                                tooltip: 'Add Song',
                                tint: SpiralsColors.accent,
                                onTap: () => showSongEditorSheet(
                                  context: context,
                                  store: store,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SummaryStrip(store: store),
                    ],
                  ),
                ),
              ),
            ),
            if (queue.isEmpty && paused.isEmpty && repertoire.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: MinimalEmptyState(
                    icon: CupertinoIcons.guitars,
                    title: 'No sections queued yet',
                    actionLabel: 'Add Song',
                    onAction: () => showSongEditorSheet(
                      context: context,
                      store: store,
                    ),
                    secondaryLabel: 'Load Burden · Opeth',
                    onSecondary: store.seedSampleSong,
                  ),
                ),
              )
            else ...[
              if (queue.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 6, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: EyebrowLabel(
                      'Up Next',
                      trailing: Icon(
                        CupertinoIcons.arrow_up_arrow_down,
                        size: 12,
                        color: SpiralsColors.textMuted,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverReorderableList(
                    itemCount: queue.length,
                    onReorderItem: store.reorderLearningQueue,
                    proxyDecorator: (child, index, animation) => Material(
                      color: Colors.transparent,
                      child: child,
                    ),
                    itemBuilder: (context, index) {
                      final sec = queue[index];
                      final song = store.songById(sec.songId);
                      if (song == null) {
                        return SizedBox.shrink(key: ValueKey(sec.id));
                      }
                      return Padding(
                        key: ValueKey(sec.id),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _QueueCard(
                          index: index,
                          section: sec,
                          song: song,
                          showDragHandle: true,
                          onTap: () => showSectionActionSheet(
                            context: context,
                            store: store,
                            section: sec,
                            song: song,
                          ),
                          onPlay: () {
                            store.selectStudioSection(sec.id);
                            context.go('/studio');
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (paused.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
                  sliver: SliverToBoxAdapter(child: EyebrowLabel('Paused')),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: paused.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final sec = paused[i];
                      final song = store.songById(sec.songId);
                      if (song == null) return const SizedBox.shrink();
                      return _QueueCard(
                        index: i,
                        section: sec,
                        song: song,
                        showDragHandle: false,
                        onTap: () => showSectionActionSheet(
                          context: context,
                          store: store,
                          section: sec,
                          song: song,
                        ),
                        onPlay: () {
                          store.selectStudioSection(sec.id);
                          context.go('/studio');
                        },
                      );
                    },
                  ),
                ),
              ],
              if (repertoire.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: EyebrowLabel('Repertoire'),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: repertoire.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final sec = repertoire[i];
                      final song = store.songById(sec.songId);
                      if (song == null) return const SizedBox.shrink();
                      return _QueueCard(
                        index: i,
                        section: sec,
                        song: song,
                        showDragHandle: false,
                        onTap: () => showSectionActionSheet(
                          context: context,
                          store: store,
                          section: sec,
                          song: song,
                        ),
                        onPlay: () {
                          store.selectStudioSection(sec.id);
                          context.go('/studio');
                        },
                      );
                    },
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ],
        );
      },
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.store});

  final SpiralsStore store;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _MetricCol(
            label: 'ACTIVE',
            value: '${store.learningQueue.length}',
            color: SpiralsColors.accent,
          ),
          _MetricCol(
            label: 'REPERTOIRE',
            value: '${store.repertoireSections.length}',
            color: SpiralsColors.sage,
          ),
          _MetricCol(
            label: 'LEARN',
            value: formatCompactDuration(store.totalLearningSeconds),
          ),
          _MetricCol(
            label: 'PRACTICE',
            value: formatCompactDuration(store.totalPracticeSeconds),
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.5,
            color: SpiralsColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: SpiralsTheme.monoMetric(
            size: 16,
            weight: FontWeight.w400,
            color: color ?? SpiralsColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.index,
    required this.section,
    required this.song,
    required this.showDragHandle,
    required this.onTap,
    required this.onPlay,
  });

  final int index;
  final SongSection section;
  final Song song;
  final bool showDragHandle;
  final VoidCallback onTap;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final isDone = section.status == SectionStatus.completed;
    final ringColor = isDone
        ? SpiralsColors.sage
        : (section.status == SectionStatus.paused
            ? SpiralsColors.slateBlue
            : SpiralsColors.accent);

    final curBpm = section.currentBpm ?? song.originalBpm;
    final nextBpm = section.nextTargetBpm(song.originalBpm);

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          if (showDragHandle) ...[
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(
                  CupertinoIcons.line_horizontal_3,
                  size: 16,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
          ],
          HairlineProgressRing(
            progress: section.progressRatio(song.originalBpm),
            size: 46,
            color: ringColor,
            child: Text(
              '$curBpm',
              style: SpiralsTheme.monoMetric(
                size: 12,
                weight: FontWeight.w500,
                color: SpiralsColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${song.title} · ${song.bandName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                      label: song.tuningLabel,
                      tint: SpiralsColors.slateBlue,
                      compact: true,
                    ),
                    if (!isDone)
                      TintedChip(
                        label: '→ $nextBpm',
                        tint: SpiralsColors.accent,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          HairlineIconButton(
            icon: CupertinoIcons.play_fill,
            tint: ringColor,
            tooltip: 'Open in Studio',
            onTap: onPlay,
          ),
        ],
      ),
    );
  }
}
