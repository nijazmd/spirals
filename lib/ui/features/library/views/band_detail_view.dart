import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

class BandDetailView extends StatelessWidget {
  const BandDetailView({
    super.key,
    required this.store,
    required this.bandId,
  });

  final SpiralsStore store;
  final String bandId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final band = store.bandById(bandId);
        final songs = store.songsForBand(bandId);

        return Scaffold(
          body: StudioBackdrop(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  sliver: SliverToBoxAdapter(
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HairlineIconButton(
                            icon: CupertinoIcons.back,
                            onTap: () => context.pop(),
                          ),
                          const SizedBox(height: 18),
                          const EyebrowLabel('Band'),
                          const SizedBox(height: 4),
                          Text(
                            band?.name ?? 'Band',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontSize: 26),
                          ),
                          if (band?.primaryGenre != null) ...[
                            const SizedBox(height: 8),
                            TintedChip(
                              label: band!.primaryGenre!,
                              tint: SpiralsColors.accent,
                              compact: true,
                            ),
                          ],
                          const SizedBox(height: 18),
                          EyebrowLabel('Songs (${songs.length})'),
                        ],
                      ),
                    ),
                  ),
                ),
                if (songs.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: MinimalEmptyState(
                      icon: CupertinoIcons.music_note,
                      title: 'No songs linked',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: songs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final song = songs[i];
                        final secs = store.sectionsForSong(song.id);
                        return GlassCard(
                          onTap: () =>
                              context.push('/library/song/${song.id}'),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      song.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 12,
                                      children: [
                                        MetaGlyph(
                                          icon: CupertinoIcons.metronome,
                                          value: '${song.originalBpm}',
                                        ),
                                        MetaGlyph(
                                          icon: CupertinoIcons.tuningfork,
                                          value: song.tuningLabel,
                                        ),
                                        MetaGlyph(
                                          icon: CupertinoIcons.layers,
                                          value: '${secs.length}',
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
                      },
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        );
      },
    );
  }
}
