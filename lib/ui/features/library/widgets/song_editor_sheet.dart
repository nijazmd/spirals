import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/music_taxonomy.dart';
import '../../../../domain/models/song.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

Future<Song?> showSongEditorSheet({
  required BuildContext context,
  required SpiralsStore store,
  Song? existing,
}) {
  return showGlassBottomSheet<Song>(
    context: context,
    builder: (ctx) => _SongEditorContent(store: store, existing: existing),
  );
}

class _SongEditorContent extends StatefulWidget {
  const _SongEditorContent({required this.store, this.existing});

  final SpiralsStore store;
  final Song? existing;

  @override
  State<_SongEditorContent> createState() => _SongEditorContentState();
}

class _SongEditorContentState extends State<_SongEditorContent> {
  final _titleCtrl = TextEditingController();
  final _bandCtrl = TextEditingController();
  final _genreCtrl = TextEditingController();
  final _tuningCtrl = TextEditingController();
  final _bpmCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _secCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tabUrlCtrl = TextEditingController();
  final _videoUrlCtrl = TextEditingController();
  final _audioUrlCtrl = TextEditingController();

  // Inline player draft inputs
  final _playerNameCtrl = TextEditingController();
  InstrumentRole _playerRole = InstrumentRole.leadGuitar;
  final List<LineupDraft> _lineup = [];

  // Inline section draft inputs (for new songs)
  final _secTitleCtrl = TextEditingController();
  int _secPlayerIndex = 0;
  bool _secMarkLearning = true;
  final _secStartBpmCtrl = TextEditingController();
  final List<SectionDraft> _sections = [];

  String _timeSignature = '4/4';
  int _capo = 0;
  bool _showLinks = false;
  bool _saving = false;
  String? _error;

  // Tap tempo state
  final List<DateTime> _taps = [];

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    if (s != null) {
      _titleCtrl.text = s.title;
      _bandCtrl.text = s.bandName;
      _genreCtrl.text = s.genre;
      _tuningCtrl.text = s.tuning;
      _capo = s.capo;
      _bpmCtrl.text = '${s.originalBpm}';
      _timeSignature = s.timeSignature;
      _keyCtrl.text = s.musicalKey;
      _minCtrl.text = '${s.durationSeconds ~/ 60}';
      _secCtrl.text = (s.durationSeconds % 60).toString().padLeft(2, '0');
      _notesCtrl.text = s.notes ?? '';
      _tabUrlCtrl.text = s.links.tabUrl ?? '';
      _videoUrlCtrl.text = s.links.videoUrl ?? '';
      _audioUrlCtrl.text = s.links.audioUrl ?? '';
      _showLinks = s.links.hasAny;
      for (final l in s.lineup) {
        _lineup.add(
          LineupDraft(
            playerId: l.playerId,
            playerName: l.playerName,
            role: l.role,
            customRole: l.customRole,
          ),
        );
      }
    } else {
      _genreCtrl.text = 'Prog Metal';
      _tuningCtrl.text = 'E Std';
      _bpmCtrl.text = '120';
      _keyCtrl.text = 'Em';
      _minCtrl.text = '4';
      _secCtrl.text = '30';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bandCtrl.dispose();
    _genreCtrl.dispose();
    _tuningCtrl.dispose();
    _bpmCtrl.dispose();
    _keyCtrl.dispose();
    _minCtrl.dispose();
    _secCtrl.dispose();
    _notesCtrl.dispose();
    _tabUrlCtrl.dispose();
    _videoUrlCtrl.dispose();
    _audioUrlCtrl.dispose();
    _playerNameCtrl.dispose();
    _secTitleCtrl.dispose();
    _secStartBpmCtrl.dispose();
    super.dispose();
  }

  void _tapTempo() {
    final now = DateTime.now();
    if (_taps.isNotEmpty &&
        now.difference(_taps.last).inMilliseconds > 2200) {
      _taps.clear();
    }
    _taps.add(now);
    if (_taps.length > 6) _taps.removeAt(0);
    if (_taps.length >= 2) {
      var totalMs = 0;
      for (var i = 1; i < _taps.length; i++) {
        totalMs += _taps[i].difference(_taps[i - 1]).inMilliseconds;
      }
      final avgMs = totalMs / (_taps.length - 1);
      if (avgMs > 180) {
        final bpm = (60000 / avgMs).round().clamp(30, 320);
        setState(() => _bpmCtrl.text = '$bpm');
      }
    }
  }

  void _addLineupPlayer() {
    final name = _playerNameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _lineup.add(LineupDraft(playerName: name, role: _playerRole));
      _playerNameCtrl.clear();
    });
  }

  void _addDraftSection({bool fullSong = false}) {
    final title = fullSong ? 'Full Song' : _secTitleCtrl.text.trim();
    if (title.isEmpty) return;

    final player = (_lineup.isNotEmpty && _secPlayerIndex < _lineup.length)
        ? _lineup[_secPlayerIndex]
        : null;
    final orig = int.tryParse(_bpmCtrl.text.trim()) ?? 120;
    final startBpm = int.tryParse(_secStartBpmCtrl.text.trim()) ??
        (orig * 0.65).round();

    setState(() {
      _sections.add(
        SectionDraft(
          title: title,
          isFullSong: fullSong,
          playerName: player?.playerName,
          role: player?.role ?? _playerRole,
          markForLearning: _secMarkLearning,
          startingBpm: _secMarkLearning ? startBpm : null,
        ),
      );
      _secTitleCtrl.clear();
      _secStartBpmCtrl.clear();
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final band = _bandCtrl.text.trim();
    if (title.isEmpty || band.isEmpty) {
      setState(() => _error = 'Song title and Band are required.');
      return;
    }

    // Include any unsaved player text still in the field.
    if (_playerNameCtrl.text.trim().isNotEmpty) {
      _addLineupPlayer();
    }

    final bpm = (int.tryParse(_bpmCtrl.text.trim()) ?? 120).clamp(20, 400);
    final mins = int.tryParse(_minCtrl.text.trim()) ?? 0;
    final secs = (int.tryParse(_secCtrl.text.trim()) ?? 0).clamp(0, 59);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final song = await widget.store.createOrUpdateSong(
        existingSongId: widget.existing?.id,
        title: title,
        bandName: band,
        genre: _genreCtrl.text.trim(),
        tuning: _tuningCtrl.text.trim(),
        capo: _capo,
        originalBpm: bpm,
        timeSignature: _timeSignature,
        musicalKey: _keyCtrl.text.trim(),
        durationSeconds: (mins * 60) + secs,
        lineupDrafts: _lineup,
        initialSections: widget.existing == null ? _sections : const [],
        links: ReferenceLinks(
          tabUrl: _tabUrlCtrl.text.trim().isEmpty
              ? null
              : _tabUrlCtrl.text.trim(),
          videoUrl: _videoUrlCtrl.text.trim().isEmpty
              ? null
              : _videoUrlCtrl.text.trim(),
          audioUrl: _audioUrlCtrl.text.trim().isEmpty
              ? null
              : _audioUrlCtrl.text.trim(),
        ),
        notes: _notesCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context, song);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final existingBands = widget.store.bands;
    final existingPlayers = widget.store.players;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEdit ? 'Edit Song' : 'New Song',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving ? 'Saving...' : 'Save',
                  style: const TextStyle(
                    color: SpiralsColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Title',
              prefixIcon: Icon(
                CupertinoIcons.music_note,
                size: 16,
                color: SpiralsColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _bandCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Band / Artist',
              prefixIcon: Icon(
                CupertinoIcons.person_3,
                size: 16,
                color: SpiralsColors.textMuted,
              ),
            ),
          ),
          if (existingBands.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final b in existingBands.take(8))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TintedChip(
                        label: b.name,
                        tint: SpiralsColors.slateBlue,
                        compact: true,
                        selected: _bandCtrl.text.trim().toLowerCase() ==
                            b.name.toLowerCase(),
                        onTap: () => setState(() => _bandCtrl.text = b.name),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const EyebrowLabel('Genre'),
          const SizedBox(height: 8),
          TextField(
            controller: _genreCtrl,
            decoration: const InputDecoration(hintText: 'Genre'),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final g in RockMetalGenres.presets)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TintedChip(
                      label: g,
                      tint: SpiralsColors.accent,
                      compact: true,
                      selected: _genreCtrl.text.trim().toLowerCase() ==
                          g.toLowerCase(),
                      onTap: () => setState(() => _genreCtrl.text = g),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const EyebrowLabel('Tuning & Specs'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _tuningCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Tuning',
                    prefixIcon: Icon(
                      CupertinoIcons.tuningfork,
                      size: 15,
                      color: SpiralsColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: SpiralsColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: SpiralsColors.hairline,
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Capo',
                        style: TextStyle(
                          fontSize: 12,
                          color: SpiralsColors.textMuted,
                        ),
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => setState(
                              () => _capo = (_capo - 1).clamp(0, 12),
                            ),
                            child: const Icon(CupertinoIcons.minus, size: 13),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '$_capo',
                              style: SpiralsTheme.monoMetric(size: 14),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(
                              () => _capo = (_capo + 1).clamp(0, 12),
                            ),
                            child: const Icon(CupertinoIcons.add, size: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in GuitarTunings.presets)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TintedChip(
                      label: t,
                      tint: SpiralsColors.slateBlue,
                      compact: true,
                      selected: _tuningCtrl.text.trim().toLowerCase() ==
                          t.toLowerCase(),
                      onTap: () => setState(() => _tuningCtrl.text = t),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _bpmCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'BPM'),
                ),
              ),
              const SizedBox(width: 6),
              HairlineIconButton(
                icon: CupertinoIcons.hand_draw,
                tooltip: 'Tap Tempo',
                tint: SpiralsColors.accent,
                size: 46,
                onTap: _tapTempo,
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _keyCtrl,
                  decoration: const InputDecoration(hintText: 'Key'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Min'),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: _secCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Sec'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final sig in TimeSignatures.presets)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TintedChip(
                      label: sig,
                      tint: SpiralsColors.sage,
                      compact: true,
                      selected: _timeSignature == sig,
                      onTap: () => setState(() => _timeSignature = sig),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const EyebrowLabel('Lineup (Players)'),
          const SizedBox(height: 8),
          if (_lineup.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < _lineup.length; i++)
                  TintedChip(
                    label: '${_lineup[i].playerName} · ${_lineup[i].role.label}',
                    icon: _lineup[i].role.icon,
                    tint: _lineup[i].role.tint,
                    selected: true,
                    onTap: () => setState(() => _lineup.removeAt(i)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _playerNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: (_) => _addLineupPlayer(),
                  decoration: const InputDecoration(
                    hintText: 'Player name',
                    prefixIcon: Icon(
                      CupertinoIcons.person,
                      size: 15,
                      color: SpiralsColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              HairlineIconButton(
                icon: CupertinoIcons.add,
                tint: SpiralsColors.accent,
                size: 46,
                tooltip: 'Add Player',
                onTap: _addLineupPlayer,
              ),
            ],
          ),
          if (existingPlayers.isNotEmpty) ...[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in existingPlayers.take(8))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TintedChip(
                        label: p.name,
                        tint: SpiralsColors.slateBlue,
                        compact: true,
                        onTap: () => setState(() {
                          _playerNameCtrl.text = p.name;
                          if (p.roles.isNotEmpty) _playerRole = p.roles.first;
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final role in InstrumentRole.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TintedChip(
                      label: role.label,
                      icon: role.icon,
                      tint: role.tint,
                      compact: true,
                      selected: _playerRole == role,
                      onTap: () => setState(() => _playerRole = role),
                    ),
                  ),
              ],
            ),
          ),
          if (!isEdit) ...[
            const SizedBox(height: 18),
            EyebrowLabel(
              'Sections',
              trailing: GestureDetector(
                onTap: () => _addDraftSection(fullSong: true),
                child: const Text(
                  '+ Full Song',
                  style: TextStyle(
                    fontSize: 11,
                    color: SpiralsColors.accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_sections.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _sections.length; i++)
                    TintedChip(
                      label:
                          '${_sections[i].title}${_sections[i].markForLearning ? ' ★' : ''}',
                      icon: _sections[i].role.icon,
                      tint: _sections[i].markForLearning
                          ? SpiralsColors.accent
                          : SpiralsColors.slateBlue,
                      selected: true,
                      onTap: () => setState(() => _sections.removeAt(i)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _secTitleCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Section (e.g. 3rd Solo)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _secStartBpmCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Start BPM'),
                  ),
                ),
                const SizedBox(width: 8),
                HairlineIconButton(
                  icon: CupertinoIcons.add,
                  tint: SpiralsColors.accent,
                  size: 46,
                  onTap: () => _addDraftSection(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TintedChip(
                  label: _secMarkLearning ? 'Queue Now' : 'Catalog Only',
                  icon: _secMarkLearning
                      ? CupertinoIcons.flame
                      : CupertinoIcons.tray,
                  tint: _secMarkLearning
                      ? SpiralsColors.accent
                      : SpiralsColors.textMuted,
                  compact: true,
                  selected: _secMarkLearning,
                  onTap: () =>
                      setState(() => _secMarkLearning = !_secMarkLearning),
                ),
                const SizedBox(width: 8),
                if (_lineup.isNotEmpty)
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _lineup.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: TintedChip(
                                label: _lineup[i].playerName,
                                tint: _lineup[i].role.tint,
                                compact: true,
                                selected: _secPlayerIndex == i,
                                onTap: () =>
                                    setState(() => _secPlayerIndex = i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => setState(() => _showLinks = !_showLinks),
            child: Row(
              children: [
                Icon(
                  _showLinks
                      ? CupertinoIcons.chevron_down
                      : CupertinoIcons.chevron_right,
                  size: 13,
                  color: SpiralsColors.textMuted,
                ),
                const SizedBox(width: 6),
                const EyebrowLabel('Links & Notes'),
              ],
            ),
          ),
          if (_showLinks) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _tabUrlCtrl,
              decoration: const InputDecoration(
                hintText: 'Tab URL',
                prefixIcon: Icon(
                  CupertinoIcons.doc_text,
                  size: 15,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _videoUrlCtrl,
              decoration: const InputDecoration(
                hintText: 'Video URL',
                prefixIcon: Icon(
                  CupertinoIcons.play_rectangle,
                  size: 15,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _audioUrlCtrl,
              decoration: const InputDecoration(
                hintText: 'Audio URL',
                prefixIcon: Icon(
                  CupertinoIcons.headphones,
                  size: 15,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Tone / gear notes'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: SpiralsColors.rose, fontSize: 12),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: SpiralsColors.accent,
                foregroundColor: SpiralsColors.canvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isEdit ? 'Save Changes' : 'Save Song',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
