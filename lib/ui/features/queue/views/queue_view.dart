import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../widgets/section_action_sheet.dart';

class QueueView extends StatefulWidget {
  const QueueView({super.key, required this.store});

  final SpiralsStore store;

  @override
  State<QueueView> createState() => _QueueViewState();
}

class _QueueViewState extends State<QueueView> {
  bool _reorderMode = false;

  Future<void> _editBpm(SongSection section, Song song) async {
    final start = section.startingBpm ?? (song.originalBpm * 0.65).round();
    final cur = section.currentBpm ?? start;
    final next = await showTempoInputDialog(
      context: context,
      initialBpm: cur,
      maxBpm: song.originalBpm,
    );
    if (next == null) return;
    await widget.store.updateCurrentBpm(section: section, currentBpm: next);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final queued = store.catalogedSections;
        final learning = store.learningQueue;
        final paused = store.pausedSections;
        final mastered = store.repertoireSections;

        final hasAny = queued.isNotEmpty ||
            learning.isNotEmpty ||
            paused.isNotEmpty ||
            mastered.isNotEmpty;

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
                              const EyebrowLabel('Practice Deck'),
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
                          HairlineIconButton(
                            icon: CupertinoIcons.add,
                            tooltip: 'Add Song',
                            tint: SpiralsColors.accent,
                            onTap: () => context.push('/library/add-song'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SummaryStrip(
                        queueCount: queued.length,
                        learningCount: learning.length,
                        masteredCount: mastered.length,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!hasAny)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MinimalEmptyState(
                        icon: CupertinoIcons.guitars,
                        title: 'No songs queued yet',
                        actionLabel: 'Add Song',
                        onAction: () => context.push('/library/add-song'),
                        secondaryLabel: 'Load Burden · Opeth',
                        onSecondary: store.seedSampleSong,
                      ),
                      const SizedBox(height: 24),
                      const _VersionFooter(),
                    ],
                  ),
                ),
              )
            else ...[
              if (learning.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: EyebrowLabel(
                      'Learning',
                      trailing: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            setState(() => _reorderMode = !_reorderMode),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _reorderMode
                                ? SpiralsColors.accent.withValues(alpha: 0.16)
                                : SpiralsColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _reorderMode
                                  ? SpiralsColors.accent.withValues(alpha: 0.45)
                                  : SpiralsColors.hairline,
                              width: 0.6,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.arrow_up_arrow_down,
                                size: 12,
                                color: _reorderMode
                                    ? SpiralsColors.accent
                                    : SpiralsColors.textMuted,
                              ),
                              if (_reorderMode) ...[
                                const SizedBox(width: 4),
                                const Text(
                                  'Done',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: SpiralsColors.accent,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverReorderableList(
                    itemCount: learning.length,
                    onReorderItem: store.reorderLearningQueue,
                    proxyDecorator: (child, index, animation) => Material(
                      color: Colors.transparent,
                      child: child,
                    ),
                    itemBuilder: (context, index) {
                      final sec = learning[index];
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
                          showDragHandle: _reorderMode,
                          onTap: () => showSectionActionSheet(
                            context: context,
                            store: store,
                            section: sec,
                            song: song,
                          ),
                          onEditBpm: () => _editBpm(sec, song),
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
              if (queued.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
                  sliver: SliverToBoxAdapter(child: EyebrowLabel('Queue')),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: queued.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final sec = queued[i];
                      final song = store.songById(sec.songId);
                      if (song == null) return const SizedBox.shrink();
                      return _QueueCard(
                        index: i,
                        section: sec,
                        song: song,
                        showDragHandle: false,
                        showTempoBar: false,
                        onTap: () => showSectionActionSheet(
                          context: context,
                          store: store,
                          section: sec,
                          song: song,
                        ),
                        onPlay: () async {
                          await store.setSectionStatus(
                            sec,
                            SectionStatus.learning,
                          );
                          store.selectStudioSection(sec.id);
                          if (context.mounted) context.go('/studio');
                        },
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
                        onEditBpm: () => _editBpm(sec, song),
                        onPlay: () {
                          store.selectStudioSection(sec.id);
                          context.go('/studio');
                        },
                      );
                    },
                  ),
                ),
              ],
              if (mastered.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: EyebrowLabel('Mastered'),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: mastered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final sec = mastered[i];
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
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 26, 20, 128),
                sliver: SliverToBoxAdapter(child: _VersionFooter()),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        appVersionLabel,
        style: TextStyle(
          fontSize: 10,
          letterSpacing: 1.2,
          color: SpiralsColors.textMuted.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({
    required this.queueCount,
    required this.learningCount,
    required this.masteredCount,
  });

  final int queueCount;
  final int learningCount;
  final int masteredCount;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _MetricCol(
            label: 'QUEUE',
            value: '$queueCount',
            color: SpiralsColors.slateBlue,
          ),
          _MetricCol(
            label: 'LEARNING',
            value: '$learningCount',
            color: SpiralsColors.accent,
          ),
          _MetricCol(
            label: 'MASTERED',
            value: '$masteredCount',
            color: SpiralsColors.sage,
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
        const SizedBox(height: 4),
        Text(
          value,
          style: SpiralsTheme.monoMetric(
            size: 20,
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
    this.showTempoBar = true,
    required this.onTap,
    this.onEditBpm,
    required this.onPlay,
  });

  final int index;
  final SongSection section;
  final Song song;
  final bool showDragHandle;
  final bool showTempoBar;
  final VoidCallback onTap;
  final VoidCallback? onEditBpm;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final isDone = section.status == SectionStatus.completed;
    final barColor = isDone
        ? SpiralsColors.sage
        : (section.status == SectionStatus.paused
            ? SpiralsColors.slateBlue
            : SpiralsColors.accent);

    final startBpm = section.startingBpm ?? (song.originalBpm * 0.65).round();
    final curBpm = section.currentBpm ?? startBpm;

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showDragHandle)
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.only(right: 12, top: 4),
                    child: Icon(
                      CupertinoIcons.line_horizontal_3,
                      size: 18,
                      color: SpiralsColors.accent,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Song Title (largest)
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 2),
                    // 2. Band Name (off color)
                    Text(
                      song.bandName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: SpiralsColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    // 3. Section Name (smaller)
                    Text(
                      section.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SpiralsColors.textMuted,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              HairlineIconButton(
                icon: CupertinoIcons.play_fill,
                tint: barColor,
                tooltip: 'Open in Studio',
                onTap: onPlay,
              ),
            ],
          ),
          const SizedBox(height: 10),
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
            ],
          ),
          if (showTempoBar) ...[
            const SizedBox(height: 14),
            TempoLinearBar(
              startBpm: startBpm,
              currentBpm: curBpm,
              originalBpm: song.originalBpm,
              milestones: section.milestones,
              color: barColor,
              onTapCurrent: isDone ? null : onEditBpm,
            ),
          ],
        ],
      ),
    );
  }
}
