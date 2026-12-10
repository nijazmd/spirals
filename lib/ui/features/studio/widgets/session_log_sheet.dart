import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/music_taxonomy.dart';
import '../../../../domain/models/practice_session.dart';
import '../../../../domain/models/song.dart';
import '../../../../domain/models/song_section.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

Future<bool?> showSessionLogSheet({
  required BuildContext context,
  required SpiralsStore store,
  required SongSection section,
  required Song song,
  required int durationSeconds,
  required TimerMode timerMode,
  int? targetSeconds,
}) {
  return showGlassBottomSheet<bool>(
    context: context,
    builder: (ctx) => _SessionLogContent(
      store: store,
      section: section,
      song: song,
      durationSeconds: durationSeconds,
      timerMode: timerMode,
      targetSeconds: targetSeconds,
    ),
  );
}

class _SessionLogContent extends StatefulWidget {
  const _SessionLogContent({
    required this.store,
    required this.section,
    required this.song,
    required this.durationSeconds,
    required this.timerMode,
    this.targetSeconds,
  });

  final SpiralsStore store;
  final SongSection section;
  final Song song;
  final int durationSeconds;
  final TimerMode timerMode;
  final int? targetSeconds;

  @override
  State<_SessionLogContent> createState() => _SessionLogContentState();
}

class _SessionLogContentState extends State<_SessionLogContent> {
  final Set<String> _selectedTags = {};
  final _cueCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late int _bpmPracticed;
  int? _bumpToBpm;
  bool _markCompleted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bpmPracticed =
        widget.section.currentBpm ?? widget.song.originalBpm;
  }

  @override
  void dispose() {
    _cueCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    setState(() => _saving = true);
    try {
      final cue = _cueCtrl.text.trim();
      final note = _noteCtrl.text.trim();
      final mistakes = <MistakeEntry>[];

      if (_selectedTags.isEmpty && (cue.isNotEmpty || note.isNotEmpty)) {
        mistakes.add(
          MistakeEntry(
            tagId: 'memory_cue',
            cue: cue.isEmpty ? null : cue,
            note: note.isEmpty ? null : note,
          ),
        );
      } else {
        var idx = 0;
        for (final tagId in _selectedTags) {
          mistakes.add(
            MistakeEntry(
              tagId: tagId,
              cue: idx == 0 && cue.isNotEmpty ? cue : null,
              note: idx == 0 && note.isNotEmpty ? note : null,
            ),
          );
          idx++;
        }
      }

      await widget.store.commitSession(
        section: widget.section,
        song: widget.song,
        durationSeconds: widget.durationSeconds > 0 ? widget.durationSeconds : 60,
        timerMode: widget.timerMode,
        targetSeconds: widget.targetSeconds,
        bpmPracticed: _bpmPracticed,
        mistakes: mistakes,
        bumpToBpm: _bumpToBpm,
        markCompleted: _markCompleted,
      );
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRep = widget.section.status == SectionStatus.completed;
    final nextTarget = widget.section.nextTargetBpm(widget.song.originalBpm);
    final canSuggestBump =
        !isRep && _selectedTags.isEmpty && _bpmPracticed < widget.song.originalBpm;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EyebrowLabel(isRep ? 'Repertoire Session' : 'Learning Session'),
                  const SizedBox(height: 4),
                  Text(
                    widget.section.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              TintedChip(
                label: formatClock(widget.durationSeconds),
                icon: CupertinoIcons.clock,
                tint: isRep ? SpiralsColors.sage : SpiralsColors.accent,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const EyebrowLabel('Log Mistakes · Metal & Rock'),
          const SizedBox(height: 10),
          for (final category in MistakeCategory.values) ...[
            Text(
              category.label,
              style: const TextStyle(
                fontSize: 11,
                color: SpiralsColors.textMuted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in GuitarMistakePresets.all
                    .where((e) => e.category == category))
                  TintedChip(
                    label: item.label,
                    tint: _selectedTags.contains(item.id)
                        ? SpiralsColors.rose
                        : SpiralsColors.textSecondary,
                    compact: true,
                    selected: _selectedTags.contains(item.id),
                    onTap: () => setState(() {
                      if (_selectedTags.contains(item.id)) {
                        _selectedTags.remove(item.id);
                      } else {
                        _selectedTags.add(item.id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _cueCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Bar / Cue (e.g. 03:18)',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Note',
                  ),
                ),
              ),
            ],
          ),
          if (!isRep) ...[
            const SizedBox(height: 18),
            const EyebrowLabel('Tempo Progress'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canSuggestBump && nextTarget > _bpmPracticed)
                  TintedChip(
                    label: 'Advance → $nextTarget BPM',
                    icon: CupertinoIcons.arrow_up_right,
                    tint: SpiralsColors.accent,
                    selected: _bumpToBpm == nextTarget,
                    onTap: () => setState(() {
                      _bumpToBpm =
                          _bumpToBpm == nextTarget ? null : nextTarget;
                    }),
                  ),
                if (_bpmPracticed + 4 <= widget.song.originalBpm &&
                    _bpmPracticed + 4 != nextTarget)
                  TintedChip(
                    label: '+4 → ${_bpmPracticed + 4} BPM',
                    icon: CupertinoIcons.plus,
                    tint: SpiralsColors.accentSoft,
                    selected: _bumpToBpm == _bpmPracticed + 4,
                    onTap: () => setState(() {
                      final target = _bpmPracticed + 4;
                      _bumpToBpm = _bumpToBpm == target ? null : target;
                    }),
                  ),
                TintedChip(
                  label: 'Mark Repertoire (${widget.song.originalBpm})',
                  icon: CupertinoIcons.check_mark_circled,
                  tint: SpiralsColors.sage,
                  selected: _markCompleted,
                  onTap: () => setState(() => _markCompleted = !_markCompleted),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _saving ? null : _commit,
              style: FilledButton.styleFrom(
                backgroundColor:
                    isRep ? SpiralsColors.sage : SpiralsColors.accent,
                foregroundColor: SpiralsColors.canvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _saving ? 'Saving...' : 'Save Session',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
