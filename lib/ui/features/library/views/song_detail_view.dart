import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/music_taxonomy.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../../queue/widgets/section_action_sheet.dart';

class SongDetailView extends StatelessWidget {
  const SongDetailView({
    super.key,
    required this.store,
    required this.songId,
  });

  final SpiralsStore store;
  final String songId;

  Future<void> _openUrl(String raw) async {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _confirmDelete(BuildContext context, Song song) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SpiralsColors.surfaceElevated,
        title: Text('Delete ${song.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: SpiralsColors.rose),
            ),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await store.deleteSong(song.id);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final song = store.songById(songId);
        if (song == null) {
          return Scaffold(
            body: StudioBackdrop(
              child: SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: HairlineIconButton(
                          icon: CupertinoIcons.back,
                          onTap: () => context.pop(),
                        ),
                      ),
                    ),
                    const Expanded(
                      child: MinimalEmptyState(
                        icon: CupertinoIcons.music_note,
                        title: 'Song not found',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final sections = store.sectionsForSong(song.id);
        final hotspots = store.mistakeFrequencyForSong(song.id).entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final learnTotal =
            sections.fold<int>(0, (sum, s) => sum + s.learningSeconds);
        final practiceTotal =
            sections.fold<int>(0, (sum, s) => sum + s.practiceSeconds);

        return Scaffold(
          body: StudioBackdrop(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              HairlineIconButton(
                                icon: CupertinoIcons.back,
                                onTap: () => context.pop(),
                              ),
                              Row(
                                children: [
                                  HairlineIconButton(
                                    icon: CupertinoIcons.pencil,
                                    tooltip: 'Edit',
                                    onTap: () => context.push(
                                      '/library/edit-song/${song.id}',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  HairlineIconButton(
                                    icon: CupertinoIcons.trash,
                                    tint: SpiralsColors.rose,
                                    tooltip: 'Delete',
                                    onTap: () => _confirmDelete(context, song),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          TintedChip(
                            label: song.bandName,
                            icon: CupertinoIcons.person_3,
                            tint: SpiralsColors.accent,
                            onTap: () =>
                                context.push('/library/band/${song.bandId}'),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            song.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontSize: 28),
                          ),
                          const SizedBox(height: 16),
                          // Structured 3x2 Spec Grid
                          GlassCard(
                            radius: 20,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'GENRE',
                                        icon: CupertinoIcons.tag,
                                        value: song.genre.isEmpty
                                            ? '—'
                                            : song.genre,
                                        valueColor: SpiralsColors.accentSoft,
                                      ),
                                    ),
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'TEMPO',
                                        icon: CupertinoIcons.metronome,
                                        value: '${song.originalBpm} BPM',
                                      ),
                                    ),
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'TUNING',
                                        icon: CupertinoIcons.tuningfork,
                                        value: song.tuning,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Divider(
                                  color: SpiralsColors.hairline,
                                  height: 1,
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'METER',
                                        icon: CupertinoIcons.time,
                                        value: song.timeSignature,
                                      ),
                                    ),
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'KEY',
                                        icon: CupertinoIcons.music_note,
                                        value: song.musicalKey,
                                      ),
                                    ),
                                    Expanded(
                                      child: _SpecCell(
                                        label: 'LENGTH',
                                        icon: CupertinoIcons.hourglass,
                                        value: song.formattedDuration,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Two distinct Stat Cards for Learning Time & Practice Time
                          Row(
                            children: [
                              Expanded(
                                child: _TimeStatCard(
                                  label: 'LEARNING TIME',
                                  value: formatCompactDuration(learnTotal),
                                  icon: CupertinoIcons.flame,
                                  accent: SpiralsColors.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _TimeStatCard(
                                  label: 'PRACTICE TIME',
                                  value: formatCompactDuration(practiceTotal),
                                  icon: CupertinoIcons.check_mark_circled,
                                  accent: SpiralsColors.sage,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (song.lineup.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const EyebrowLabel('Lineup'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final l in song.lineup)
                                TintedChip(
                                  label: '${l.playerName} · ${l.displayRole}',
                                  icon: l.role.icon,
                                  tint: l.role.tint,
                                  onTap: l.playerId.isEmpty
                                      ? null
                                      : () => context.push(
                                            '/library/player/${l.playerId}',
                                          ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (song.links.hasAny || song.notes != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: GlassCard(
                        radius: 16,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (song.links.hasAny)
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (song.links.tabUrl != null)
                                    TintedChip(
                                      label: 'Tab',
                                      icon: CupertinoIcons.doc_text,
                                      tint: SpiralsColors.accent,
                                      onTap: () =>
                                          _openUrl(song.links.tabUrl!),
                                    ),
                                  if (song.links.videoUrl != null)
                                    TintedChip(
                                      label: 'Video',
                                      icon: CupertinoIcons.play_rectangle,
                                      tint: SpiralsColors.slateBlue,
                                      onTap: () =>
                                          _openUrl(song.links.videoUrl!),
                                    ),
                                  if (song.links.audioUrl != null)
                                    TintedChip(
                                      label: 'Audio',
                                      icon: CupertinoIcons.headphones,
                                      tint: SpiralsColors.sage,
                                      onTap: () =>
                                          _openUrl(song.links.audioUrl!),
                                    ),
                                ],
                              ),
                            if (song.links.hasAny && song.notes != null)
                              const SizedBox(height: 10),
                            if (song.notes != null)
                              Text(
                                song.notes!,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: EyebrowLabel(
                      'Sections',
                      trailing: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showAddSectionSheet(context, song),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.add,
                              size: 13,
                              color: SpiralsColors.accent,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 12,
                                color: SpiralsColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (sections.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: GlassCard(
                        onTap: () => _showAddSectionSheet(context, song),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.add_circled,
                              size: 17,
                              color: SpiralsColors.accent,
                            ),
                            SizedBox(width: 8),
                            Text('Add section or full song'),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: sections.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _SectionRowCard(
                        section: sections[i],
                        song: song,
                        store: store,
                      ),
                    ),
                  ),
                if (hotspots.isNotEmpty) ...[
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                    sliver: SliverToBoxAdapter(child: EyebrowLabel('Hotspots')),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in hotspots.take(6))
                            TintedChip(
                              label:
                                  '${GuitarMistakePresets.byId(entry.key)?.label ?? entry.key} · ${entry.value}',
                              tint: SpiralsColors.rose,
                              compact: true,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 90)),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddSectionSheet(BuildContext context, Song song) {
    final titleCtrl = TextEditingController();
    final startBpmCtrl = TextEditingController(
      text: '${(song.originalBpm * 0.65).round()}',
    );
    var isFullSong = false;
    var startLearning = true;
    var role = song.lineup.isNotEmpty
        ? song.lineup.first.role
        : InstrumentRole.leadGuitar;
    SongLineupEntry? selectedPlayer =
        song.lineup.isNotEmpty ? song.lineup.first : null;

    return showGlassBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Section',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  TintedChip(
                    label: 'Full Song',
                    tint: SpiralsColors.accent,
                    compact: true,
                    selected: isFullSong,
                    onTap: () => setModalState(() {
                      isFullSong = !isFullSong;
                      if (isFullSong) titleCtrl.text = 'Full Song';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'Section (e.g. 3rd Solo, Intro)',
                ),
              ),
              if (song.lineup.isNotEmpty) ...[
                const SizedBox(height: 14),
                const EyebrowLabel('Player'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final l in song.lineup)
                      TintedChip(
                        label: '${l.playerName} · ${l.displayRole}',
                        icon: l.role.icon,
                        tint: l.role.tint,
                        compact: true,
                        selected: selectedPlayer?.playerId == l.playerId &&
                            selectedPlayer?.role == l.role,
                        onTap: () => setModalState(() {
                          selectedPlayer = l;
                          role = l.role;
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              const EyebrowLabel('Role'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in InstrumentRole.values)
                    TintedChip(
                      label: r.label,
                      icon: r.icon,
                      tint: r.tint,
                      compact: true,
                      selected: role == r,
                      onTap: () => setModalState(() => role = r),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  TintedChip(
                    label: startLearning ? 'Learn Now' : 'Queue Only',
                    icon: startLearning
                        ? CupertinoIcons.flame
                        : CupertinoIcons.tray,
                    tint: startLearning
                        ? SpiralsColors.accent
                        : SpiralsColors.textMuted,
                    selected: startLearning,
                    onTap: () =>
                        setModalState(() => startLearning = !startLearning),
                  ),
                  const SizedBox(width: 10),
                  if (startLearning)
                    Expanded(
                      child: TextField(
                        controller: startBpmCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          hintText: 'Start BPM',
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: () async {
                    final name = titleCtrl.text.trim();
                    if (name.isEmpty) return;
                    final bpm = int.tryParse(startBpmCtrl.text.trim());
                    await store.addSection(
                      song: song,
                      title: name,
                      isFullSong: isFullSong,
                      playerId: selectedPlayer?.playerId,
                      playerName: selectedPlayer?.playerName,
                      role: role,
                      startLearning: startLearning,
                      startingBpm: bpm,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: SpiralsColors.accent,
                    foregroundColor: SpiralsColors.canvas,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Save Section'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecCell extends StatelessWidget {
  const _SpecCell({
    required this.label,
    required this.icon,
    required this.value,
    this.valueColor,
  });

  final String label;
  final IconData icon;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: SpiralsColors.textMuted),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                letterSpacing: 1.4,
                color: SpiralsColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: valueColor ?? SpiralsColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _TimeStatCard extends StatelessWidget {
  const _TimeStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      borderColor: accent.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w500,
                  color: accent,
                ),
              ),
              Icon(icon, size: 14, color: accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: SpiralsTheme.monoMetric(
              size: 22,
              weight: FontWeight.w400,
              color: SpiralsColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionRowCard extends StatelessWidget {
  const _SectionRowCard({
    required this.section,
    required this.song,
    required this.store,
  });

  final SongSection section;
  final Song song;
  final SpiralsStore store;

  @override
  Widget build(BuildContext context) {
    final start = section.startingBpm ?? (song.originalBpm * 0.65).round();
    final cur = section.currentBpm ?? start;

    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: () => showSectionActionSheet(
        context: context,
        store: store,
        section: section,
        song: song,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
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
                          label: section.status.label,
                          tint: section.status.tint,
                          compact: true,
                        ),
                        if (section.totalSeconds > 0)
                          TintedChip(
                            label: formatCompactDuration(section.totalSeconds),
                            icon: CupertinoIcons.clock,
                            tint: SpiralsColors.textSecondary,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (section.status == SectionStatus.cataloged)
                HairlineIconButton(
                  icon: CupertinoIcons.flame,
                  tint: SpiralsColors.accent,
                  tooltip: 'Start Learning',
                  onTap: () => store.setSectionStatus(
                    section,
                    SectionStatus.learning,
                  ),
                )
              else
                HairlineIconButton(
                  icon: CupertinoIcons.play_fill,
                  tint: section.status.tint,
                  tooltip: 'Studio',
                  onTap: () {
                    store.selectStudioSection(section.id);
                    context.go('/studio');
                  },
                ),
            ],
          ),
          if (section.status != SectionStatus.cataloged) ...[
            const SizedBox(height: 12),
            TempoLinearBar(
              startBpm: start,
              currentBpm: cur,
              originalBpm: song.originalBpm,
              milestones: section.milestones,
              color: section.status.tint,
              onTapCurrent: section.status == SectionStatus.completed
                  ? null
                  : () async {
                      final next = await showTempoInputDialog(
                        context: context,
                        initialBpm: cur,
                        maxBpm: song.originalBpm,
                      );
                      if (next != null) {
                        await store.updateCurrentBpm(
                          section: section,
                          currentBpm: next,
                        );
                      }
                    },
            ),
          ],
        ],
      ),
    );
  }
}
