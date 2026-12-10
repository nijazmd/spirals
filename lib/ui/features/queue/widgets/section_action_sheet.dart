import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';

/// Modal bottom sheet to configure tempo ladder, status, or launch Studio.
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
  late int _startBpm;
  late int _currentBpm;
  late List<int> _milestones;
  final _milestoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final orig = widget.song.originalBpm;
    _startBpm = widget.section.startingBpm ?? (orig * 0.65).round();
    _currentBpm = widget.section.currentBpm ?? _startBpm;
    _milestones = [...widget.section.milestones]..sort();
  }

  @override
  void dispose() {
    _milestoneCtrl.dispose();
    super.dispose();
  }

  void _addMilestone() {
    final val = int.tryParse(_milestoneCtrl.text.trim());
    if (val == null || val <= 20 || val >= widget.song.originalBpm) return;
    if (!_milestones.contains(val)) {
      setState(() {
        _milestones = [..._milestones, val]..sort();
      });
    }
    _milestoneCtrl.clear();
  }

  Future<void> _saveTempos() async {
    await widget.store.updateSectionTempos(
      section: widget.section,
      startingBpm: _startBpm,
      currentBpm: _currentBpm,
      milestones: _milestones,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sec = widget.section;
    final orig = widget.song.originalBpm;
    final nextTarget = sec.copyWith(
      startingBpm: _startBpm,
      currentBpm: _currentBpm,
      milestones: _milestones,
    ).nextTargetBpm(orig);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
                      sec.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.song.title} · ${widget.song.bandName}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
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
                label: widget.song.tuningLabel,
                icon: CupertinoIcons.tuningfork,
                tint: SpiralsColors.slateBlue,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const EyebrowLabel('Tempo Ladder (BPM)'),
          const SizedBox(height: 10),
          GlassCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _BpmStepper(
                      label: 'START',
                      value: _startBpm,
                      onChanged: (v) => setState(
                        () => _startBpm = v.clamp(20, orig),
                      ),
                    ),
                    _BpmStepper(
                      label: 'CURRENT',
                      value: _currentBpm,
                      highlight: true,
                      onChanged: (v) => setState(
                        () => _currentBpm = v.clamp(20, orig),
                      ),
                    ),
                    _StaticBpmMetric(label: 'NEXT', value: nextTarget),
                    _StaticBpmMetric(label: 'ORIG', value: orig),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: SpiralsColors.hairline, height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final m in _milestones)
                            TintedChip(
                              label: '$m',
                              tint: m <= _currentBpm
                                  ? SpiralsColors.sage
                                  : SpiralsColors.accent,
                              icon: m <= _currentBpm
                                  ? CupertinoIcons.check_mark
                                  : CupertinoIcons.flag,
                              compact: true,
                              onTap: () => setState(() => _milestones.remove(m)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: TextField(
                          controller: _milestoneCtrl,
                          keyboardType: TextInputType.number,
                          onSubmitted: (_) => _addMilestone(),
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Add target BPM (< $orig)',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    HairlineIconButton(
                      icon: CupertinoIcons.add,
                      onTap: _addMilestone,
                      tooltip: 'Add Milestone',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await _saveTempos();
                    widget.store.selectStudioSection(sec.id);
                    if (!context.mounted) return;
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
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () async {
                  await _saveTempos();
                  if (context.mounted) Navigator.pop(context);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: SpiralsColors.textPrimary,
                  side: const BorderSide(
                    color: SpiralsColors.hairlineStrong,
                    width: 0.6,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Save'),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
                      startingBpm: _startBpm,
                      milestones: _milestones,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              if (sec.status != SectionStatus.completed)
                TintedChip(
                  label: 'Repertoire',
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

class _BpmStepper extends StatelessWidget {
  const _BpmStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.highlight = false,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.4,
            color: SpiralsColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () => onChanged(value - 2),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  CupertinoIcons.minus,
                  size: 13,
                  color: SpiralsColors.textSecondary,
                ),
              ),
            ),
            Text(
              '$value',
              style: SpiralsTheme.monoMetric(
                size: 17,
                weight: FontWeight.w400,
                color: highlight
                    ? SpiralsColors.accent
                    : SpiralsColors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () => onChanged(value + 2),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  CupertinoIcons.add,
                  size: 13,
                  color: SpiralsColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StaticBpmMetric extends StatelessWidget {
  const _StaticBpmMetric({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.4,
            color: SpiralsColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$value',
          style: SpiralsTheme.monoMetric(
            size: 17,
            weight: FontWeight.w300,
            color: SpiralsColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
