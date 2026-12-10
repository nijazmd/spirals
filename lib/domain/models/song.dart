import 'music_taxonomy.dart';

/// A band member / musician assigned to a role on a specific song.
class SongLineupEntry {
  const SongLineupEntry({
    required this.playerId,
    required this.playerName,
    required this.role,
    this.customRole,
  });

  final String playerId;
  final String playerName;
  final InstrumentRole role;
  final String? customRole;

  String get displayRole =>
      (customRole != null && customRole!.trim().isNotEmpty)
          ? customRole!.trim()
          : role.label;

  SongLineupEntry copyWith({
    String? playerId,
    String? playerName,
    InstrumentRole? role,
    String? customRole,
  }) {
    return SongLineupEntry(
      playerId: playerId ?? this.playerId,
      playerName: playerName ?? this.playerName,
      role: role ?? this.role,
      customRole: customRole ?? this.customRole,
    );
  }

  Map<String, dynamic> toMap() => {
        'playerId': playerId,
        'playerName': playerName,
        'role': role.id,
        'customRole': customRole,
      };

  factory SongLineupEntry.fromMap(Map<String, dynamic> map) => SongLineupEntry(
        playerId: map['playerId'] as String? ?? '',
        playerName: map['playerName'] as String? ?? '',
        role: InstrumentRole.fromId(map['role'] as String?),
        customRole: map['customRole'] as String?,
      );
}

/// Optional external links for tabs, lesson videos, or tracks.
class ReferenceLinks {
  const ReferenceLinks({
    this.tabUrl,
    this.videoUrl,
    this.audioUrl,
  });

  final String? tabUrl;
  final String? videoUrl;
  final String? audioUrl;

  bool get hasAny =>
      (tabUrl?.trim().isNotEmpty ?? false) ||
      (videoUrl?.trim().isNotEmpty ?? false) ||
      (audioUrl?.trim().isNotEmpty ?? false);

  ReferenceLinks copyWith({
    String? tabUrl,
    String? videoUrl,
    String? audioUrl,
  }) {
    return ReferenceLinks(
      tabUrl: tabUrl ?? this.tabUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      audioUrl: audioUrl ?? this.audioUrl,
    );
  }

  Map<String, dynamic> toMap() => {
        'tabUrl': tabUrl,
        'videoUrl': videoUrl,
        'audioUrl': audioUrl,
      };

  factory ReferenceLinks.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ReferenceLinks();
    return ReferenceLinks(
      tabUrl: map['tabUrl'] as String?,
      videoUrl: map['videoUrl'] as String?,
      audioUrl: map['audioUrl'] as String?,
    );
  }
}

/// Core song entity in the user's library.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.bandId,
    required this.bandName,
    required this.genre,
    required this.tuning,
    this.capo = 0,
    required this.originalBpm,
    required this.timeSignature,
    required this.musicalKey,
    required this.durationSeconds,
    this.lineup = const [],
    this.links = const ReferenceLinks(),
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String bandId;
  final String bandName;
  final String genre;
  final String tuning;
  final int capo;
  final int originalBpm;
  final String timeSignature;
  final String musicalKey;
  final int durationSeconds;
  final List<SongLineupEntry> lineup;
  final ReferenceLinks links;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get formattedDuration {
    final mins = durationSeconds ~/ 60;
    final secs = durationSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String get tuningLabel => capo > 0 ? '$tuning · Capo $capo' : tuning;

  Song copyWith({
    String? id,
    String? title,
    String? bandId,
    String? bandName,
    String? genre,
    String? tuning,
    int? capo,
    int? originalBpm,
    String? timeSignature,
    String? musicalKey,
    int? durationSeconds,
    List<SongLineupEntry>? lineup,
    ReferenceLinks? links,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      bandId: bandId ?? this.bandId,
      bandName: bandName ?? this.bandName,
      genre: genre ?? this.genre,
      tuning: tuning ?? this.tuning,
      capo: capo ?? this.capo,
      originalBpm: originalBpm ?? this.originalBpm,
      timeSignature: timeSignature ?? this.timeSignature,
      musicalKey: musicalKey ?? this.musicalKey,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      lineup: lineup ?? this.lineup,
      links: links ?? this.links,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'bandId': bandId,
        'bandName': bandName,
        'genre': genre,
        'tuning': tuning,
        'capo': capo,
        'originalBpm': originalBpm,
        'timeSignature': timeSignature,
        'musicalKey': musicalKey,
        'durationSeconds': durationSeconds,
        'lineup': lineup.map((e) => e.toMap()).toList(),
        'links': links.toMap(),
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Song.fromMap(Map<String, dynamic> map) {
    final rawLineup = (map['lineup'] as List<dynamic>? ?? [])
        .map((e) => SongLineupEntry.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    return Song(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      bandId: map['bandId'] as String? ?? '',
      bandName: map['bandName'] as String? ?? '',
      genre: map['genre'] as String? ?? 'Metal',
      tuning: map['tuning'] as String? ?? 'E Std',
      capo: (map['capo'] as num?)?.toInt() ?? 0,
      originalBpm: (map['originalBpm'] as num?)?.toInt() ?? 120,
      timeSignature: map['timeSignature'] as String? ?? '4/4',
      musicalKey: map['musicalKey'] as String? ?? 'Em',
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      lineup: rawLineup,
      links: ReferenceLinks.fromMap(
        map['links'] != null
            ? Map<String, dynamic>.from(map['links'] as Map)
            : null,
      ),
      notes: map['notes'] as String?,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
