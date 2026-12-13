import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

/// Modal bottom sheet for quick section status, direct Current BPM typing, or launching Studio.
Future<void> showSectionActionSheet({
  required BuildContext context,
  required SpiralsStore store,
  required SongSection section,
  required Song song,
}) {
  return showGlassBottomSheet(
    context: context,
    builder: (ctx) => _SectionActionContent(
      store: store,
      section: section,
      song: song,
    ),
  );
}

class _SectionActionContent extends StatefulWidget {
  const _SectionActionContent({
    required this.store,
    required this.section,
    required this.song,
  });

  final SpiralsStore store;
  final SongSection section;
  final Song song;

  @override
  State<_SectionActionContent> createState() => _SectionActionContentState();
}

class _SectionActionContentState extends State<_SectionActionContent> {
  late int _currentBpm;

  @override
  void initState() {
    super.initState();
    final orig = widget.song.originalBpm;
    final start = widget.section.startingBpm ?? (orig * 0.65).round();
    _currentBpm = widget.section.currentBpm ?? start;
  }

  Future<void> _editCurrentBpm() async {
    final next = await showTempoInputDialog(
      context: context,
      initialBpm: _currentBpm,
      maxBpm: widget.song.originalBpm,
    );
    if (next == null) return;
    setState(() => _currentBpm = next);
    await widget.store.updateCurrentBpm(
      section: widget.section,
      currentBpm: next,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sec = widget.section;
    final orig = widget.song.originalBpm;
    final start = sec.startingBpm ?? (orig * 0.65).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.song.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.song.bandName} · ${sec.title}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              HairlineIconButton(
                icon: CupertinoIcons.pencil,
                tooltip: 'Edit Song',
                onTap: () {
                  Navigator.pop(context);
                  context.push('/library/edit-song/${widget.song.id}');
                },
              ),
              const SizedBox(width: 8),
              HairlineIconButton(
                icon: CupertinoIcons.music_note,
                tooltip: 'Open Song',
                onTap: () {
                  Navigator.pop(context);
                  context.push('/library/song/${widget.song.id}');
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TintedChip(
                label: sec.playerName ?? sec.displayRole,
                icon: sec.role.icon,
                tint: sec.role.tint,
                compact: true,
              ),
              TintedChip(
                label: sec.status.label,
                tint: sec.status.tint,
                compact: true,
              ),
              TintedChip(
                label: widget.song.tuning,
                icon: CupertinoIcons.tuningfork,
                tint: SpiralsColors.slateBlue,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const EyebrowLabel('Tempo'),
          const SizedBox(height: 10),
          GlassCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            child: TempoLinearBar(
              startBpm: start,
              currentBpm: _currentBpm,
              originalBpm: orig,
              milestones: sec.milestones,
              color: sec.status.tint,
              onTapCurrent: _editCurrentBpm,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                widget.store.selectStudioSection(sec.id);
                Navigator.pop(context);
                context.go('/studio');
              },
              icon: const Icon(CupertinoIcons.play_fill, size: 15),
              label: const Text('Start Studio'),
              style: FilledButton.styleFrom(
                backgroundColor: SpiralsColors.accent,
                foregroundColor: SpiralsColors.canvas,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const EyebrowLabel('Status'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (sec.status != SectionStatus.learning)
                TintedChip(
                  label: 'Learn',
                  icon: CupertinoIcons.flame,
                  tint: SpiralsColors.accent,
                  onTap: () async {
                    await widget.store.setSectionStatus(
                      sec,
                      SectionStatus.learning,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              if (sec.status != SectionStatus.completed)
                TintedChip(
                  label: 'Mastered',
                  icon: CupertinoIcons.check_mark_circled,
                  tint: SpiralsColors.sage,
                  onTap: () async {
                    await widget.store.setSectionStatus(
                      sec,
                      SectionStatus.completed,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              if (sec.status == SectionStatus.learning)
                TintedChip(
                  label: 'Pause',
                  icon: CupertinoIcons.pause,
                  tint: SpiralsColors.slateBlue,
                  onTap: () async {
                    await widget.store.setSectionStatus(
                      sec,
                      SectionStatus.paused,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              if (sec.status != SectionStatus.cancelled)
                TintedChip(
                  label: 'Drop',
                  icon: CupertinoIcons.xmark,
                  tint: SpiralsColors.rose,
                  onTap: () async {
                    await widget.store.setSectionStatus(
                      sec,
                      SectionStatus.cancelled,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
