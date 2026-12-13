import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/band.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

enum _LibrarySegment { songs, bands, players }

class LibraryView extends StatefulWidget {
  const LibraryView({super.key, required this.store});

  final SpiralsStore store;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  _LibrarySegment _segment = _LibrarySegment.songs;
  String _query = '';
  String? _genreFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final genres = widget.store.savedGenres;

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
                              const EyebrowLabel('Catalog'),
                              const SizedBox(height: 4),
                              Text(
                                'Library',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                            ],
                          ),
                          HairlineIconButton(
                            icon: CupertinoIcons.add,
                            tint: SpiralsColors.accent,
                            tooltip: 'Add Song',
                            onTap: () => context.push('/library/add-song'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: const InputDecoration(
                          hintText: 'Search',
                          prefixIcon: Icon(
                            CupertinoIcons.search,
                            size: 16,
                            color: SpiralsColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _SegmentChip(
                            label: 'Songs',
                            count: widget.store.songs.length,
                            selected: _segment == _LibrarySegment.songs,
                            onTap: () => setState(
                              () => _segment = _LibrarySegment.songs,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SegmentChip(
                            label: 'Bands',
                            count: widget.store.bands.length,
                            selected: _segment == _LibrarySegment.bands,
                            onTap: () => setState(
                              () => _segment = _LibrarySegment.bands,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SegmentChip(
                            label: 'Players',
                            count: widget.store.players.length,
                            selected: _segment == _LibrarySegment.players,
                            onTap: () => setState(
                              () => _segment = _LibrarySegment.players,
                            ),
                          ),
                        ],
                      ),
                      if (_segment == _LibrarySegment.songs &&
                          genres.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: TintedChip(
                                  label: 'All',
                                  tint: SpiralsColors.textSecondary,
                                  compact: true,
                                  selected: _genreFilter == null,
                                  onTap: () =>
                                      setState(() => _genreFilter = null),
                                ),
                              ),
                              for (final g in genres)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: TintedChip(
                                    label: g,
                                    tint: SpiralsColors.accent,
                                    compact: true,
                                    selected: _genreFilter == g,
                                    onTap: () => setState(
                                      () => _genreFilter =
                                          _genreFilter == g ? null : g,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            ..._buildListSlivers(context),
            const SliverToBoxAdapter(child: SizedBox(height: 128)),
          ],
        );
      },
    );
  }

  List<Widget> _buildListSlivers(BuildContext context) {
    final q = _query.toLowerCase();

    if (_segment == _LibrarySegment.songs) {
      final filtered = widget.store.songs.where((s) {
        if (_genreFilter != null && s.genre != _genreFilter) return false;
        if (q.isEmpty) return true;
        return s.title.toLowerCase().contains(q) ||
            s.bandName.toLowerCase().contains(q) ||
            s.genre.toLowerCase().contains(q) ||
            s.tuning.toLowerCase().contains(q) ||
            s.lineup.any((l) => l.playerName.toLowerCase().contains(q));
      }).toList();

      if (filtered.isEmpty) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              child: MinimalEmptyState(
                icon: CupertinoIcons.music_note_list,
                title: 'No songs found',
                actionLabel: 'Add Song',
                onAction: () => context.push('/library/add-song'),
              ),
            ),
          ),
        ];
      }

      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _SongCard(
              song: filtered[i],
              sections: widget.store.sectionsForSong(filtered[i].id),
              onTap: () => context.push('/library/song/${filtered[i].id}'),
            ),
          ),
        ),
      ];
    }

    if (_segment == _LibrarySegment.bands) {
      final filtered = widget.store.bands.where((b) {
        if (q.isEmpty) return true;
        return b.name.toLowerCase().contains(q);
      }).toList();

      if (filtered.isEmpty) {
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: MinimalEmptyState(
              icon: CupertinoIcons.person_3,
              title: 'No bands yet',
            ),
          ),
        ];
      }

      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _BandCard(
              band: filtered[i],
              songCount: widget.store.songsForBand(filtered[i].id).length,
              onTap: () => context.push('/library/band/${filtered[i].id}'),
            ),
          ),
        ),
      ];
    }

    final filtered = widget.store.players.where((p) {
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q);
    }).toList();

    if (filtered.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: MinimalEmptyState(
            icon: CupertinoIcons.person,
            title: 'No players yet',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _PlayerCard(
            player: filtered[i],
            songCount: widget.store.songsForPlayer(filtered[i].id).length,
            onTap: () => context.push('/library/player/${filtered[i].id}'),
          ),
        ),
      ),
    ];
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? SpiralsColors.surfaceInteractive
              : SpiralsColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? SpiralsColors.accent.withValues(alpha: 0.45)
                : SpiralsColors.hairline,
            width: 0.6,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected
                    ? SpiralsColors.textPrimary
                    : SpiralsColors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: SpiralsTheme.monoMetric(
                size: 11,
                color: selected
                    ? SpiralsColors.accent
                    : SpiralsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SongCard extends StatelessWidget {
  const _SongCard({
    required this.song,
    required this.sections,
    required this.onTap,
  });

  final Song song;
  final List<SongSection> sections;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final learningCount =
        sections.where((s) => s.status == SectionStatus.learning).length;
    final repCount =
        sections.where((s) => s.status == SectionStatus.completed).length;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.bandName,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (song.genre.isNotEmpty)
                TintedChip(
                  label: song.genre,
                  tint: SpiralsColors.accent,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: SpiralsColors.hairline, height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              MetaGlyph(
                icon: CupertinoIcons.metronome,
                value: '${song.originalBpm}',
              ),
              MetaGlyph(
                icon: CupertinoIcons.tuningfork,
                value: song.tuning,
              ),
              MetaGlyph(
                icon: CupertinoIcons.time,
                value: song.timeSignature,
              ),
              MetaGlyph(
                icon: CupertinoIcons.music_note,
                value: song.musicalKey,
              ),
              if (learningCount > 0)
                MetaGlyph(
                  icon: CupertinoIcons.flame,
                  value: '$learningCount',
                  color: SpiralsColors.accent,
                )
              else if (repCount > 0)
                MetaGlyph(
                  icon: CupertinoIcons.check_mark_circled,
                  value: '$repCount',
                  color: SpiralsColors.sage,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BandCard extends StatelessWidget {
  const _BandCard({
    required this.band,
    required this.songCount,
    required this.onTap,
  });

  final Band band;
  final int songCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: SpiralsColors.chipFill(SpiralsColors.accent),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SpiralsColors.chipBorder(SpiralsColors.accent),
                width: 0.5,
              ),
            ),
            child: const Icon(
              CupertinoIcons.person_3,
              size: 18,
              color: SpiralsColors.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(band.name, style: Theme.of(context).textTheme.titleMedium),
                if (band.primaryGenre != null && band.primaryGenre!.isNotEmpty)
                  Text(
                    band.primaryGenre!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          Text(
            '$songCount',
            style: SpiralsTheme.monoMetric(
              size: 15,
              color: SpiralsColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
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

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.songCount,
    required this.onTap,
  });

  final Player player;
  final int songCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: SpiralsColors.chipFill(SpiralsColors.sage),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SpiralsColors.chipBorder(SpiralsColors.sage),
                width: 0.5,
              ),
            ),
            child: const Icon(
              CupertinoIcons.person,
              size: 18,
              color: SpiralsColors.sage,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final role in player.roles)
                      TintedChip(
                        label: role.label,
                        tint: role.tint,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '$songCount',
            style: SpiralsTheme.monoMetric(
              size: 15,
              color: SpiralsColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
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
