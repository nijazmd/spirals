import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

class PlayerDetailView extends StatelessWidget {
  const PlayerDetailView({
    super.key,
    required this.store,
    required this.playerId,
  });

  final SpiralsStore store;
  final String playerId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final player = store.playerById(playerId);
        final songs = store.songsForPlayer(playerId);
        final sections = store.sectionsForPlayer(playerId);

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
                          const EyebrowLabel('Player'),
                          const SizedBox(height: 4),
                          Text(
                            player?.name ?? 'Player',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontSize: 26),
                          ),
                          if (player != null && player.roles.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final r in player.roles)
                                  TintedChip(
                                    label: r.label,
                                    icon: r.icon,
                                    tint: r.tint,
                                    compact: true,
                                  ),
                              ],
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
                      icon: CupertinoIcons.person,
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
                        final roleEntries = song.lineup
                            .where((l) => l.playerId == playerId)
                            .toList();
                        final playerSecs = sections
                            .where((s) => s.songId == song.id)
                            .toList();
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
                                    const SizedBox(height: 2),
                                    Text(
                                      song.bandName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final entry in roleEntries)
                                          TintedChip(
                                            label: entry.displayRole,
                                            icon: entry.role.icon,
                                            tint: entry.role.tint,
                                            compact: true,
                                          ),
                                        for (final sec in playerSecs)
                                          TintedChip(
                                            label: sec.title,
                                            tint: sec.status.tint,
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
