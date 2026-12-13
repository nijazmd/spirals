import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/music_taxonomy.dart';
import '../../../../domain/models/song.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

const List<String> _keyRoots = [
  'A',
  'A#',
  'B',
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
];

const List<int> _meterNumerators = [2, 3, 4, 5, 6, 7, 9, 12];
const List<int> _meterDenominators = [4, 8, 16];

/// Dedicated full-page Add / Edit Song screen (avoids bottom-sheet keyboard issues).
class SongEditorView extends StatefulWidget {
  const SongEditorView({
    super.key,
    required this.store,
    this.existingSongId,
  });

  final SpiralsStore store;
  final String? existingSongId;

  @override
  State<SongEditorView> createState() => _SongEditorViewState();
}

class _SongEditorViewState extends State<SongEditorView> {
  final _titleCtrl = TextEditingController();
  final _bandCtrl = TextEditingController();
  final _bandFocus = FocusNode();
  bool _showBandDropdown = false;

  final _genreCtrl = TextEditingController();
  final _tuningCtrl = TextEditingController();
  final _bpmCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _secCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tabUrlCtrl = TextEditingController();
  final _videoUrlCtrl = TextEditingController();
  final _audioUrlCtrl = TextEditingController();

  // Key selection state
  String _keyRoot = 'A';
  bool _isMajor = false; // default Minor

  // Time signature state
  int _sigNum = 4;
  int _sigDen = 4;

  // Lineup drafts
  final _playerNameCtrl = TextEditingController();
  InstrumentRole _playerRole = InstrumentRole.leadGuitar;
  final List<LineupDraft> _lineup = [];

  // Section drafts (both new & existing sections)
  final _secTitleCtrl = TextEditingController();
  final _secStartBpmCtrl = TextEditingController();
  final _secMilestonesCtrl = TextEditingController();
  int _secPlayerIndex = 0;
  bool _secMarkLearning = true;
  final List<SectionDraft> _sections = [];

  bool _showLinks = false;
  bool _saving = false;
  String? _error;

  final List<DateTime> _taps = [];

  Song? get _existing => widget.existingSongId != null
      ? widget.store.songById(widget.existingSongId!)
      : null;

  @override
  void initState() {
    super.initState();
    _bandFocus.addListener(() {
      if (mounted) {
        setState(() => _showBandDropdown = _bandFocus.hasFocus);
      }
    });

    final s = _existing;
    if (s != null) {
      _titleCtrl.text = s.title;
      _bandCtrl.text = s.bandName;
      _genreCtrl.text = s.genre;
      _tuningCtrl.text = s.tuning;
      _bpmCtrl.text = '${s.originalBpm}';
      _parseKey(s.musicalKey);
      _parseTimeSig(s.timeSignature);
      _minCtrl.text = (s.durationSeconds ~/ 60).toString().padLeft(2, '0');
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
      for (final sec in widget.store.sectionsForSong(s.id)) {
        _sections.add(
          SectionDraft(
            id: sec.id,
            title: sec.title,
            isFullSong: sec.isFullSong,
            playerName: sec.playerName,
            role: sec.role,
            customRole: sec.customRole,
            markForLearning: sec.status.id == 'learning',
            startingBpm: sec.startingBpm,
            milestones: sec.milestones,
          ),
        );
      }
    } else {
      _tuningCtrl.text = 'E Std';
      _bpmCtrl.text = '120';
      _minCtrl.text = '04';
      _secCtrl.text = '30';
    }
  }

  void _parseKey(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    if (trimmed.endsWith('m')) {
      _isMajor = false;
      final root = trimmed.substring(0, trimmed.length - 1);
      if (_keyRoots.contains(root)) _keyRoot = root;
    } else {
      _isMajor = true;
      if (_keyRoots.contains(trimmed)) _keyRoot = trimmed;
    }
  }

  void _parseTimeSig(String raw) {
    final parts = raw.split('/');
    if (parts.length == 2) {
      _sigNum = int.tryParse(parts[0].trim()) ?? 4;
      _sigDen = int.tryParse(parts[1].trim()) ?? 4;
    }
  }

  String get _formattedKey => _isMajor ? _keyRoot : '${_keyRoot}m';
  String get _formattedTimeSig => '$_sigNum/$_sigDen';

  @override
  void dispose() {
    _bandFocus.dispose();
    _titleCtrl.dispose();
    _bandCtrl.dispose();
    _genreCtrl.dispose();
    _tuningCtrl.dispose();
    _bpmCtrl.dispose();
    _minCtrl.dispose();
    _secCtrl.dispose();
    _notesCtrl.dispose();
    _tabUrlCtrl.dispose();
    _videoUrlCtrl.dispose();
    _audioUrlCtrl.dispose();
    _playerNameCtrl.dispose();
    _secTitleCtrl.dispose();
    _secStartBpmCtrl.dispose();
    _secMilestonesCtrl.dispose();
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

  List<int> _parseMilestones(String raw, int origBpm) {
    final list = <int>[];
    for (final part in raw.split(',')) {
      final v = int.tryParse(part.trim());
      if (v != null && v > 20 && v < origBpm) {
        list.add(v);
      }
    }
    return list.toSet().toList()..sort();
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
    final milestones = _parseMilestones(_secMilestonesCtrl.text, orig);

    setState(() {
      _sections.add(
        SectionDraft(
          title: title,
          isFullSong: fullSong,
          playerName: player?.playerName,
          role: player?.role ?? _playerRole,
          markForLearning: _secMarkLearning,
          startingBpm: startBpm,
          milestones: milestones,
        ),
      );
      _secTitleCtrl.clear();
      _secStartBpmCtrl.clear();
      _secMilestonesCtrl.clear();
    });
  }

  Future<void> _editExistingSectionDialog(int index) async {
    final sec = _sections[index];
    final orig = int.tryParse(_bpmCtrl.text.trim()) ?? 120;
    final startCtrl = TextEditingController(
      text: '${sec.startingBpm ?? (orig * 0.65).round()}',
    );
    final msCtrl = TextEditingController(
      text: sec.milestones.join(', '),
    );

    final updated = await showDialog<SectionDraft>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SpiralsColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SpiralsColors.hairlineStrong, width: 0.6),
        ),
        title: Text(sec.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const EyebrowLabel('Starting BPM'),
            const SizedBox(height: 6),
            TextField(
              controller: startCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(hintText: 'Starting BPM'),
            ),
            const SizedBox(height: 14),
            const EyebrowLabel('Milestones (comma separated)'),
            const SizedBox(height: 6),
            TextField(
              controller: msCtrl,
              decoration: const InputDecoration(hintText: 'e.g. 90, 105, 120'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final start = (int.tryParse(startCtrl.text.trim()) ??
                      (orig * 0.65).round())
                  .clamp(20, orig);
              final ms = _parseMilestones(msCtrl.text, orig);
              Navigator.pop(
                ctx,
                SectionDraft(
                  id: sec.id,
                  title: sec.title,
                  isFullSong: sec.isFullSong,
                  playerName: sec.playerName,
                  role: sec.role,
                  customRole: sec.customRole,
                  markForLearning: sec.markForLearning,
                  startingBpm: start,
                  milestones: ms,
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: SpiralsColors.accent,
              foregroundColor: SpiralsColors.canvas,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    startCtrl.dispose();
    msCtrl.dispose();

    if (updated != null) {
      setState(() => _sections[index] = updated);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final band = _bandCtrl.text.trim();
    if (title.isEmpty || band.isEmpty) {
      setState(() => _error = 'Song title and Band are required.');
      return;
    }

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
      await widget.store.createOrUpdateSong(
        existingSongId: widget.existingSongId,
        title: title,
        bandName: band,
        genre: _genreCtrl.text.trim(),
        tuning: _tuningCtrl.text.trim(),
        originalBpm: bpm,
        timeSignature: _formattedTimeSig,
        musicalKey: _formattedKey,
        durationSeconds: (mins * 60) + secs,
        lineupDrafts: _lineup,
        sectionDrafts: _sections,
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
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _existing != null;
    final bandQuery = _bandCtrl.text.trim().toLowerCase();
    final matchingBands = widget.store.bands.where((b) {
      if (bandQuery.isEmpty) return true;
      return b.name.toLowerCase().contains(bandQuery);
    }).toList();
    final savedGenres = widget.store.savedGenres;
    final existingPlayers = widget.store.players;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: StudioBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        HairlineIconButton(
                          icon: CupertinoIcons.back,
                          onTap: () => context.pop(),
                        ),
                        Text(
                          isEdit ? 'Edit Song' : 'New Song',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _saving ? null : _save,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: SpiralsColors.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: SpiralsColors.accent.withValues(alpha: 0.4),
                                width: 0.6,
                              ),
                            ),
                            child: Text(
                              _saving ? 'Saving' : 'Save',
                              style: const TextStyle(
                                color: SpiralsColors.accent,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 80),
                      children: [
                        const EyebrowLabel('Song'),
                        const SizedBox(height: 8),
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
                        const SizedBox(height: 12),
                        // Hybrid Band Select + Add input
                        TextField(
                          controller: _bandCtrl,
                          focusNode: _bandFocus,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) =>
                              setState(() => _showBandDropdown = true),
                          decoration: InputDecoration(
                            hintText: 'Band / Artist (select or type new)',
                            prefixIcon: const Icon(
                              CupertinoIcons.person_3,
                              size: 16,
                              color: SpiralsColors.textMuted,
                            ),
                            suffixIcon: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(
                                () => _showBandDropdown = !_showBandDropdown,
                              ),
                              child: Icon(
                                _showBandDropdown
                                    ? CupertinoIcons.chevron_up
                                    : CupertinoIcons.chevron_down,
                                size: 15,
                                color: SpiralsColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        if (_showBandDropdown && matchingBands.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          GlassCard(
                            radius: 14,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: [
                                for (final b in matchingBands.take(6))
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      setState(() {
                                        _bandCtrl.text = b.name;
                                        _showBandDropdown = false;
                                      });
                                      _bandFocus.unfocus();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            CupertinoIcons.person_3,
                                            size: 14,
                                            color: SpiralsColors.accent,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              b.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge,
                                            ),
                                          ),
                                          if (b.primaryGenre != null &&
                                              b.primaryGenre!.isNotEmpty)
                                            Text(
                                              b.primaryGenre!,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: SpiralsColors.textMuted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        const EyebrowLabel('Genre'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _genreCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Enter genre',
                            prefixIcon: Icon(
                              CupertinoIcons.tag,
                              size: 15,
                              color: SpiralsColors.textMuted,
                            ),
                          ),
                        ),
                        if (savedGenres.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final g in savedGenres)
                                TintedChip(
                                  label: g,
                                  tint: SpiralsColors.accent,
                                  compact: true,
                                  selected:
                                      _genreCtrl.text.trim().toLowerCase() ==
                                          g.toLowerCase(),
                                  onTap: () =>
                                      setState(() => _genreCtrl.text = g),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        const EyebrowLabel('Tuning'),
                        const SizedBox(height: 8),
                        TextField(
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
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in GuitarTunings.presets)
                              TintedChip(
                                label: t,
                                tint: SpiralsColors.slateBlue,
                                compact: true,
                                selected:
                                    _tuningCtrl.text.trim().toLowerCase() ==
                                        t.toLowerCase(),
                                onTap: () =>
                                    setState(() => _tuningCtrl.text = t),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const EyebrowLabel('Tempo (BPM)'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _bpmCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  hintText: 'Original BPM',
                                  prefixIcon: Icon(
                                    CupertinoIcons.metronome,
                                    size: 16,
                                    color: SpiralsColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            HairlineIconButton(
                              icon: CupertinoIcons.hand_draw,
                              tooltip: 'Tap Tempo',
                              tint: SpiralsColors.accent,
                              size: 48,
                              onTap: _tapTempo,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Key Selector: Root chips + single Minor/Major toggle
                        EyebrowLabel(
                          'Key · $_formattedKey',
                          trailing: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _isMajor = !_isMajor),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: (_isMajor
                                        ? SpiralsColors.sage
                                        : SpiralsColors.accent)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: (_isMajor
                                          ? SpiralsColors.sage
                                          : SpiralsColors.accent)
                                      .withValues(alpha: 0.45),
                                  width: 0.6,
                                ),
                              ),
                              child: Text(
                                _isMajor ? 'Major' : 'Minor',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: _isMajor
                                      ? SpiralsColors.sage
                                      : SpiralsColors.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final root in _keyRoots)
                              TintedChip(
                                label: _isMajor ? root : '${root}m',
                                tint: _isMajor
                                    ? SpiralsColors.sage
                                    : SpiralsColors.accent,
                                compact: true,
                                selected: _keyRoot == root,
                                onTap: () => setState(() => _keyRoot = root),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Time Signature Selector: separate Left (beats) & Right (unit)
                        EyebrowLabel('Time Signature · $_formattedTimeSig'),
                        const SizedBox(height: 10),
                        GlassCard(
                          radius: 16,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Beats',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: SpiralsColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final n in _meterNumerators)
                                    TintedChip(
                                      label: '$n',
                                      tint: SpiralsColors.accent,
                                      compact: true,
                                      selected: _sigNum == n,
                                      onTap: () => setState(() => _sigNum = n),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Unit',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: SpiralsColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final d in _meterDenominators)
                                    TintedChip(
                                      label: '/ $d',
                                      tint: SpiralsColors.sage,
                                      compact: true,
                                      selected: _sigDen == d,
                                      onTap: () => setState(() => _sigDen = d),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const EyebrowLabel('Song Length'),
                        const SizedBox(height: 8),
                        DurationColonInput(
                          minutesController: _minCtrl,
                          secondsController: _secCtrl,
                        ),
                        const SizedBox(height: 22),
                        const EyebrowLabel('Lineup (Players)'),
                        const SizedBox(height: 8),
                        if (_lineup.isNotEmpty) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (var i = 0; i < _lineup.length; i++)
                                TintedChip(
                                  label:
                                      '${_lineup[i].playerName} · ${_lineup[i].role.label}',
                                  icon: _lineup[i].role.icon,
                                  tint: _lineup[i].role.tint,
                                  selected: true,
                                  onTap: () =>
                                      setState(() => _lineup.removeAt(i)),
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
                              size: 48,
                              tooltip: 'Add Player',
                              onTap: _addLineupPlayer,
                            ),
                          ],
                        ),
                        if (existingPlayers.isNotEmpty) ...[
                          const SizedBox(height: 8),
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
                                        if (p.roles.isNotEmpty) {
                                          _playerRole = p.roles.first;
                                        }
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
                                    onTap: () =>
                                        setState(() => _playerRole = role),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        EyebrowLabel(
                          'Sections & Start Tempo',
                          trailing: GestureDetector(
                            behavior: HitTestBehavior.opaque,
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
                          for (var i = 0; i < _sections.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                radius: 14,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                onTap: () => _editExistingSectionDialog(i),
                                child: Row(
                                  children: [
                                    Icon(
                                      _sections[i].role.icon,
                                      size: 15,
                                      color: _sections[i].role.tint,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _sections[i].title,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge,
                                          ),
                                          Text(
                                            'Start ${_sections[i].startingBpm ?? '-'} BPM'
                                            '${_sections[i].milestones.isNotEmpty ? ' · Targets ${_sections[i].milestones.join(', ')}' : ''}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: SpiralsColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_sections[i].id == null)
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(
                                          () => _sections.removeAt(i),
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.all(6),
                                          child: Icon(
                                            CupertinoIcons.xmark,
                                            size: 14,
                                            color: SpiralsColors.rose,
                                          ),
                                        ),
                                      )
                                    else
                                      const Icon(
                                        CupertinoIcons.pencil,
                                        size: 14,
                                        color: SpiralsColors.textMuted,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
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
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  hintText: 'Start BPM',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            HairlineIconButton(
                              icon: CupertinoIcons.add,
                              tint: SpiralsColors.accent,
                              size: 48,
                              onTap: () => _addDraftSection(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _secMilestonesCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Milestones BPM (optional, e.g. 90, 110)',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TintedChip(
                              label: _secMarkLearning
                                  ? 'Start Learning'
                                  : 'Queue Only',
                              icon: _secMarkLearning
                                  ? CupertinoIcons.flame
                                  : CupertinoIcons.tray,
                              tint: _secMarkLearning
                                  ? SpiralsColors.accent
                                  : SpiralsColors.textMuted,
                              compact: true,
                              selected: _secMarkLearning,
                              onTap: () => setState(
                                () => _secMarkLearning = !_secMarkLearning,
                              ),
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
                                          padding:
                                              const EdgeInsets.only(right: 6),
                                          child: TintedChip(
                                            label: _lineup[i].playerName,
                                            tint: _lineup[i].role.tint,
                                            compact: true,
                                            selected: _secPlayerIndex == i,
                                            onTap: () => setState(
                                              () => _secPlayerIndex = i,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              setState(() => _showLinks = !_showLinks),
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
                            decoration: const InputDecoration(
                              hintText: 'Tone / gear notes',
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: SpiralsColors.rose,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 26),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
