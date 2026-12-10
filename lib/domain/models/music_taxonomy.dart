import 'package:flutter/cupertino.dart';

import '../../ui/core/theme/spirals_theme.dart';

/// Pre-configured musician roles for a song lineup or learnable section.
enum InstrumentRole {
  rhythmGuitar('rhythm_guitar', 'Rhythm', Color(0xFFD98A4E)),
  leadGuitar('lead_guitar', 'Lead', Color(0xFFE0B467)),
  rhythmAndLead('rhythm_lead', 'Rhythm + Lead', Color(0xFFCD7F6A)),
  bass('bass', 'Bass', Color(0xFF7B9EB8)),
  keys('keys', 'Keys', Color(0xFF9D8EC4)),
  drums('drums', 'Drums', Color(0xFF8AA096)),
  vocals('vocals', 'Vocals', Color(0xFFC48FA3)),
  other('other', 'Other', SpiralsColors.slateBlue);

  const InstrumentRole(this.id, this.label, this.tint);

  final String id;
  final String label;
  final Color tint;

  IconData get icon => switch (this) {
        InstrumentRole.rhythmGuitar => CupertinoIcons.guitars,
        InstrumentRole.leadGuitar => CupertinoIcons.bolt,
        InstrumentRole.rhythmAndLead => CupertinoIcons.waveform,
        InstrumentRole.bass => CupertinoIcons.tuningfork,
        InstrumentRole.keys => CupertinoIcons.piano,
        InstrumentRole.drums => CupertinoIcons.circle_grid_hex,
        InstrumentRole.vocals => CupertinoIcons.mic,
        InstrumentRole.other => CupertinoIcons.music_note,
      };

  static InstrumentRole fromId(String? value) {
    return InstrumentRole.values.firstWhere(
      (r) => r.id == value,
      orElse: () => InstrumentRole.rhythmGuitar,
    );
  }
}

/// Curated rock & metal genres for fast selection.
abstract final class RockMetalGenres {
  static const List<String> presets = [
    'Prog Metal',
    'Death Metal',
    'Melodeath',
    'Thrash Metal',
    'Heavy Metal',
    'Djent',
    'Doom Metal',
    'Power Metal',
    'Prog Rock',
    'Classic Rock',
    'Hard Rock',
    'Alt Rock',
  ];
}

/// Common electric guitar tunings for rock & metal.
abstract final class GuitarTunings {
  static const List<String> presets = [
    'E Std',
    'Eb Std',
    'D Std',
    'C# Std',
    'C Std',
    'Drop D',
    'Drop C#',
    'Drop C',
    'Drop B',
    'Drop A',
    '7-Str B Std',
    '7-Str Drop A',
    'Open C',
    'DADGAD',
  ];
}

/// Common meter signatures including progressive / odd time.
abstract final class TimeSignatures {
  static const List<String> presets = [
    '4/4',
    '6/8',
    '3/4',
    '7/8',
    '5/4',
    '12/8',
    '9/8',
    '5/8',
  ];
}

/// Categories for metal & rock guitar technique mistakes.
enum MistakeCategory {
  timing('Timing'),
  picking('Picking'),
  fretting('Fretting'),
  control('Control');

  const MistakeCategory(this.label);
  final String label;
}

/// Pre-built common mistakes for metal/rock rhythm and lead guitar.
class GuitarMistakePreset {
  const GuitarMistakePreset({
    required this.id,
    required this.label,
    required this.category,
  });

  final String id;
  final String label;
  final MistakeCategory category;
}

abstract final class GuitarMistakePresets {
  static const List<GuitarMistakePreset> all = [
    // Timing
    GuitarMistakePreset(
      id: 'rushing',
      label: 'Rushing',
      category: MistakeCategory.timing,
    ),
    GuitarMistakePreset(
      id: 'dragging',
      label: 'Dragging',
      category: MistakeCategory.timing,
    ),
    GuitarMistakePreset(
      id: 'beat_drop',
      label: 'Beat Drop',
      category: MistakeCategory.timing,
    ),
    GuitarMistakePreset(
      id: 'odd_meter',
      label: 'Odd Meter',
      category: MistakeCategory.timing,
    ),
    // Right Hand / Picking
    GuitarMistakePreset(
      id: 'alt_picking',
      label: 'Alt Picking',
      category: MistakeCategory.picking,
    ),
    GuitarMistakePreset(
      id: 'downpicking',
      label: 'Downpicking',
      category: MistakeCategory.picking,
    ),
    GuitarMistakePreset(
      id: 'string_skip',
      label: 'String Skip',
      category: MistakeCategory.picking,
    ),
    GuitarMistakePreset(
      id: 'palm_mute',
      label: 'Palm Mute',
      category: MistakeCategory.picking,
    ),
    GuitarMistakePreset(
      id: 'gallop',
      label: 'Gallop',
      category: MistakeCategory.picking,
    ),
    GuitarMistakePreset(
      id: 'sweep_sync',
      label: 'Sweep Sync',
      category: MistakeCategory.picking,
    ),
    // Left Hand / Fretting
    GuitarMistakePreset(
      id: 'fret_buzz',
      label: 'Fret Buzz',
      category: MistakeCategory.fretting,
    ),
    GuitarMistakePreset(
      id: 'bend_pitch',
      label: 'Bend Pitch',
      category: MistakeCategory.fretting,
    ),
    GuitarMistakePreset(
      id: 'vibrato',
      label: 'Vibrato',
      category: MistakeCategory.fretting,
    ),
    GuitarMistakePreset(
      id: 'legato',
      label: 'Legato',
      category: MistakeCategory.fretting,
    ),
    GuitarMistakePreset(
      id: 'wide_stretch',
      label: 'Stretch',
      category: MistakeCategory.fretting,
    ),
    GuitarMistakePreset(
      id: 'chord_shift',
      label: 'Chord Shift',
      category: MistakeCategory.fretting,
    ),
    // Control & Noise
    GuitarMistakePreset(
      id: 'string_noise',
      label: 'String Noise',
      category: MistakeCategory.control,
    ),
    GuitarMistakePreset(
      id: 'pick_slant',
      label: 'Pick Slant',
      category: MistakeCategory.control,
    ),
    GuitarMistakePreset(
      id: 'dynamics',
      label: 'Dynamics',
      category: MistakeCategory.control,
    ),
    GuitarMistakePreset(
      id: 'memory_cue',
      label: 'Memory Cue',
      category: MistakeCategory.control,
    ),
  ];

  static GuitarMistakePreset? byId(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }
}
