import 'dart:ui';

import '../../ui/core/theme/spirals_theme.dart';
import 'music_taxonomy.dart';

/// Lifecycle state for a learnable song section (or full song).
enum SectionStatus {
  cataloged('cataloged', 'Cataloged', SpiralsColors.textMuted),
  learning('learning', 'Learning', SpiralsColors.accent),
  paused('paused', 'Paused', SpiralsColors.slateBlue),
  completed('completed', 'Repertoire', SpiralsColors.sage),
  cancelled('cancelled', 'Dropped', SpiralsColors.rose);

  const SectionStatus(this.id, this.label, this.tint);

  final String id;
  final String label;
  final Color tint;

  static SectionStatus fromId(String? value) {
    return SectionStatus.values.firstWhere(
      (s) => s.id == value,
      orElse: () => SectionStatus.cataloged,
    );
  }
}

/// A learnable section of a song (e.g. "3rd Solo" or "Full Song") bound to a player/role.
class SongSection {
  const SongSection({
    required this.id,
    required this.songId,
    required this.title,
    this.isFullSong = false,
    this.playerId,
    this.playerName,
    this.role = InstrumentRole.leadGuitar,
    this.customRole,
    this.status = SectionStatus.cataloged,
    this.queueOrder = 0,
    this.startingBpm,
    this.currentBpm,
    this.milestones = const [],
    this.learningSeconds = 0,
    this.practiceSeconds = 0,
    this.lastPracticedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String songId;
  final String title;
  final bool isFullSong;
  final String? playerId;
  final String? playerName;
  final InstrumentRole role;
  final String? customRole;
  final SectionStatus status;
  final int queueOrder;
  final int? startingBpm;
  final int? currentBpm;

  /// Ordered target BPM milestones below originalBpm.
  final List<int> milestones;

  /// Time tracked while status == learning.
  final int learningSeconds;

  /// Time tracked after completed (Repertoire maintenance).
  final int practiceSeconds;

  final DateTime? lastPracticedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayRole =>
      (customRole != null && customRole!.trim().isNotEmpty)
          ? customRole!.trim()
          : role.label;

  int get totalSeconds => learningSeconds + practiceSeconds;

  /// Next unreached BPM target above currentBpm (or originalBpm as final target).
  int nextTargetBpm(int originalBpm) {
    final cur = currentBpm ?? startingBpm ?? (originalBpm * 0.6).round();
    final sorted = [...milestones]..sort();
    for (final m in sorted) {
      if (m > cur && m < originalBpm) return m;
    }
    return originalBpm;
  }

  /// Normalized 0..1 progress from startingBpm (or 0) toward originalBpm.
  double progressRatio(int originalBpm) {
    if (status == SectionStatus.completed) return 1.0;
    if (originalBpm <= 0) return 0.0;
    final start = startingBpm ?? (originalBpm * 0.5).round();
    final cur = currentBpm ?? start;
    if (cur >= originalBpm) return 1.0;
    final span = (originalBpm - start).clamp(1, 500);
    return ((cur - start) / span).clamp(0.05, 1.0);
  }

  SongSection copyWith({
    String? id,
    String? songId,
    String? title,
    bool? isFullSong,
    String? playerId,
    String? playerName,
    InstrumentRole? role,
    String? customRole,
    SectionStatus? status,
    int? queueOrder,
    int? startingBpm,
    int? currentBpm,
    List<int>? milestones,
    int? learningSeconds,
    int? practiceSeconds,
    DateTime? lastPracticedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SongSection(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      title: title ?? this.title,
      isFullSong: isFullSong ?? this.isFullSong,
      playerId: playerId ?? this.playerId,
      playerName: playerName ?? this.playerName,
      role: role ?? this.role,
      customRole: customRole ?? this.customRole,
      status: status ?? this.status,
      queueOrder: queueOrder ?? this.queueOrder,
      startingBpm: startingBpm ?? this.startingBpm,
      currentBpm: currentBpm ?? this.currentBpm,
      milestones: milestones ?? this.milestones,
      learningSeconds: learningSeconds ?? this.learningSeconds,
      practiceSeconds: practiceSeconds ?? this.practiceSeconds,
      lastPracticedAt: lastPracticedAt ?? this.lastPracticedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'songId': songId,
        'title': title,
        'isFullSong': isFullSong,
        'playerId': playerId,
        'playerName': playerName,
        'role': role.id,
        'customRole': customRole,
        'status': status.id,
        'queueOrder': queueOrder,
        'startingBpm': startingBpm,
        'currentBpm': currentBpm,
        'milestones': milestones,
        'learningSeconds': learningSeconds,
        'practiceSeconds': practiceSeconds,
        'lastPracticedAt': lastPracticedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory SongSection.fromMap(Map<String, dynamic> map) => SongSection(
        id: map['id'] as String,
        songId: map['songId'] as String? ?? '',
        title: map['title'] as String? ?? 'Full Song',
        isFullSong: map['isFullSong'] as bool? ?? false,
        playerId: map['playerId'] as String?,
        playerName: map['playerName'] as String?,
        role: InstrumentRole.fromId(map['role'] as String?),
        customRole: map['customRole'] as String?,
        status: SectionStatus.fromId(map['status'] as String?),
        queueOrder: (map['queueOrder'] as num?)?.toInt() ?? 0,
        startingBpm: (map['startingBpm'] as num?)?.toInt(),
        currentBpm: (map['currentBpm'] as num?)?.toInt(),
        milestones: (map['milestones'] as List<dynamic>? ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
        learningSeconds: (map['learningSeconds'] as num?)?.toInt() ?? 0,
        practiceSeconds: (map['practiceSeconds'] as num?)?.toInt() ?? 0,
        lastPracticedAt: map['lastPracticedAt'] != null
            ? DateTime.tryParse(map['lastPracticedAt'] as String)
            : null,
        createdAt:
            DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt:
            DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}
