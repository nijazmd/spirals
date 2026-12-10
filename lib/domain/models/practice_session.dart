import 'music_taxonomy.dart';

/// Distinguishes learning a new piece from maintaining mastered repertoire.
enum SessionCategory {
  learning('learning', 'Learning'),
  practice('practice', 'Repertoire');

  const SessionCategory(this.id, this.label);
  final String id;
  final String label;

  static SessionCategory fromId(String? value) {
    return SessionCategory.values.firstWhere(
      (c) => c.id == value,
      orElse: () => SessionCategory.learning,
    );
  }
}

enum TimerMode {
  countUp('up', 'Up'),
  countDown('down', 'Down');

  const TimerMode(this.id, this.label);
  final String id;
  final String label;

  static TimerMode fromId(String? value) {
    return TimerMode.values.firstWhere(
      (m) => m.id == value,
      orElse: () => TimerMode.countUp,
    );
  }
}

/// A single logged technique/timing mistake from a session.
class MistakeEntry {
  const MistakeEntry({
    required this.tagId,
    this.cue,
    this.note,
  });

  final String tagId;
  final String? cue;
  final String? note;

  String get tagLabel => GuitarMistakePresets.byId(tagId)?.label ?? tagId;

  Map<String, dynamic> toMap() => {
        'tagId': tagId,
        'cue': cue,
        'note': note,
      };

  factory MistakeEntry.fromMap(Map<String, dynamic> map) => MistakeEntry(
        tagId: map['tagId'] as String? ?? '',
        cue: map['cue'] as String?,
        note: map['note'] as String?,
      );
}

/// Completed studio session saved to Firestore.
class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.songId,
    required this.songTitle,
    required this.bandName,
    required this.sectionId,
    required this.sectionTitle,
    this.playerName,
    required this.roleLabel,
    required this.category,
    required this.timerMode,
    required this.durationSeconds,
    this.targetSeconds,
    required this.bpmPracticed,
    this.mistakes = const [],
    this.bumpedToBpm,
    required this.createdAt,
  });

  final String id;
  final String songId;
  final String songTitle;
  final String bandName;
  final String sectionId;
  final String sectionTitle;
  final String? playerName;
  final String roleLabel;
  final SessionCategory category;
  final TimerMode timerMode;
  final int durationSeconds;
  final int? targetSeconds;
  final int bpmPracticed;
  final List<MistakeEntry> mistakes;
  final int? bumpedToBpm;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'songId': songId,
        'songTitle': songTitle,
        'bandName': bandName,
        'sectionId': sectionId,
        'sectionTitle': sectionTitle,
        'playerName': playerName,
        'roleLabel': roleLabel,
        'category': category.id,
        'timerMode': timerMode.id,
        'durationSeconds': durationSeconds,
        'targetSeconds': targetSeconds,
        'bpmPracticed': bpmPracticed,
        'mistakes': mistakes.map((m) => m.toMap()).toList(),
        'bumpedToBpm': bumpedToBpm,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PracticeSession.fromMap(Map<String, dynamic> map) => PracticeSession(
        id: map['id'] as String,
        songId: map['songId'] as String? ?? '',
        songTitle: map['songTitle'] as String? ?? '',
        bandName: map['bandName'] as String? ?? '',
        sectionId: map['sectionId'] as String? ?? '',
        sectionTitle: map['sectionTitle'] as String? ?? '',
        playerName: map['playerName'] as String?,
        roleLabel: map['roleLabel'] as String? ?? 'Guitar',
        category: SessionCategory.fromId(map['category'] as String?),
        timerMode: TimerMode.fromId(map['timerMode'] as String?),
        durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
        targetSeconds: (map['targetSeconds'] as num?)?.toInt(),
        bpmPracticed: (map['bpmPracticed'] as num?)?.toInt() ?? 100,
        mistakes: (map['mistakes'] as List<dynamic>? ?? [])
            .map((e) => MistakeEntry.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        bumpedToBpm: (map['bumpedToBpm'] as num?)?.toInt(),
        createdAt:
            DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}
