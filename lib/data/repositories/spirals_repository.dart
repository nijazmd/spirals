import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../domain/models/band.dart';
import '../../domain/models/music_taxonomy.dart';
import '../../domain/models/player.dart';
import '../../domain/models/practice_session.dart';
import '../../domain/models/song.dart';
import '../../domain/models/song_section.dart';
import '../services/firestore_service.dart';

class SpiralsRepository {
  SpiralsRepository({required FirestoreService firestoreService})
      : _fs = firestoreService;

  final FirestoreService _fs;
  static const _uuid = Uuid();

  Stream<List<Band>> watchBands(String uid) => _fs.watchBands(uid);
  Stream<List<Player>> watchPlayers(String uid) => _fs.watchPlayers(uid);
  Stream<List<Song>> watchSongs(String uid) => _fs.watchSongs(uid);
  Stream<List<SongSection>> watchSections(String uid) => _fs.watchSections(uid);
  Stream<List<PracticeSession>> watchSessions(String uid) =>
      _fs.watchSessions(uid);

  Future<Band> resolveOrCreateBand({
    required String uid,
    required String bandName,
    required List<Band> existingBands,
    String? genre,
  }) async {
    final normalized = bandName.trim().toLowerCase();
    for (final b in existingBands) {
      if (b.name.trim().toLowerCase() == normalized) {
        return b;
      }
    }
    final created = Band(
      id: _uuid.v4(),
      name: bandName.trim(),
      primaryGenre: genre,
      createdAt: DateTime.now(),
    );
    await _fs.upsertBand(uid, created);
    return created;
  }

  Future<Player> resolveOrCreatePlayer({
    required String uid,
    required String playerName,
    required InstrumentRole role,
    required List<Player> existingPlayers,
  }) async {
    final normalized = playerName.trim().toLowerCase();
    for (final p in existingPlayers) {
      if (p.name.trim().toLowerCase() == normalized) {
        if (!p.roles.contains(role)) {
          final updated = p.copyWith(roles: [...p.roles, role]);
          await _fs.upsertPlayer(uid, updated);
          return updated;
        }
        return p;
      }
    }
    final created = Player(
      id: _uuid.v4(),
      name: playerName.trim(),
      roles: [role],
      createdAt: DateTime.now(),
    );
    await _fs.upsertPlayer(uid, created);
    return created;
  }

  Future<void> saveSong(String uid, Song song) => _fs.upsertSong(uid, song);

  Future<void> saveSection(String uid, SongSection section) =>
      _fs.upsertSection(uid, section);

  Future<void> saveSectionsBatch(String uid, List<SongSection> sections) =>
      _fs.upsertSectionsBatch(uid, sections);

  Future<void> addSession(String uid, PracticeSession session) =>
      _fs.addSession(uid, session);

  Future<void> deleteSong(String uid, String songId, List<String> sectionIds) =>
      _fs.deleteSongCascade(uid, songId, sectionIds);

  Future<void> deleteSection(String uid, String sectionId) =>
      _fs.deleteSection(uid, sectionId);

  String exportBundleJson({
    required List<Band> bands,
    required List<Player> players,
    required List<Song> songs,
    required List<SongSection> sections,
    required List<PracticeSession> sessions,
  }) {
    final payload = {
      'app': 'Spirals',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'bands': bands.map((e) => e.toMap()).toList(),
      'players': players.map((e) => e.toMap()).toList(),
      'songs': songs.map((e) => e.toMap()).toList(),
      'sections': sections.map((e) => e.toMap()).toList(),
      'sessions': sessions.map((e) => e.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importBundleJson(String uid, String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final bands = (decoded['bands'] as List<dynamic>? ?? [])
        .map((e) => Band.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final players = (decoded['players'] as List<dynamic>? ?? [])
        .map((e) => Player.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final songs = (decoded['songs'] as List<dynamic>? ?? [])
        .map((e) => Song.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final sections = (decoded['sections'] as List<dynamic>? ?? [])
        .map((e) => SongSection.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final sessions = (decoded['sessions'] as List<dynamic>? ?? [])
        .map(
            (e) => PracticeSession.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    await _fs.importBundle(
      uid: uid,
      bands: bands,
      players: players,
      songs: songs,
      sections: sections,
      sessions: sessions,
    );
    return songs.length;
  }

  /// Optional 1-tap sample data based on Burden by Opeth.
  Future<void> seedSampleSong(String uid) async {
    final now = DateTime.now();
    final bandId = _uuid.v4();
    final akerfeldtId = _uuid.v4();
    final akessonId = _uuid.v4();
    final songId = _uuid.v4();

    final band = Band(
      id: bandId,
      name: 'Opeth',
      primaryGenre: 'Prog Metal',
      createdAt: now,
    );
    final akerfeldt = Player(
      id: akerfeldtId,
      name: 'Mikael Åkerfeldt',
      roles: const [InstrumentRole.rhythmGuitar, InstrumentRole.vocals],
      createdAt: now,
    );
    final akesson = Player(
      id: akessonId,
      name: 'Fredrik Åkesson',
      roles: const [InstrumentRole.leadGuitar],
      createdAt: now,
    );

    final song = Song(
      id: songId,
      title: 'Burden',
      bandId: bandId,
      bandName: 'Opeth',
      genre: 'Prog Metal',
      tuning: 'E Std',
      originalBpm: 134,
      timeSignature: '6/8',
      musicalKey: 'Dm',
      durationSeconds: 461,
      lineup: [
        SongLineupEntry(
          playerId: akessonId,
          playerName: 'Fredrik Åkesson',
          role: InstrumentRole.leadGuitar,
        ),
        SongLineupEntry(
          playerId: akerfeldtId,
          playerName: 'Mikael Åkerfeldt',
          role: InstrumentRole.rhythmGuitar,
        ),
      ],
      notes: 'Clean neck pickup for intro; warm bridge humbucker for 3rd solo.',
      createdAt: now,
      updatedAt: now,
    );

    final solo3 = SongSection(
      id: _uuid.v4(),
      songId: songId,
      title: '3rd Solo',
      playerId: akessonId,
      playerName: 'Fredrik Åkesson',
      role: InstrumentRole.leadGuitar,
      status: SectionStatus.learning,
      queueOrder: 0,
      startingBpm: 76,
      currentBpm: 94,
      milestones: const [105, 120],
      learningSeconds: 2700,
      lastPracticedAt: now.subtract(const Duration(days: 1)),
      createdAt: now,
      updatedAt: now,
    );

    final rhythm = SongSection(
      id: _uuid.v4(),
      songId: songId,
      title: 'Main Arpeggio & Verses',
      playerId: akerfeldtId,
      playerName: 'Mikael Åkerfeldt',
      role: InstrumentRole.rhythmGuitar,
      status: SectionStatus.cataloged,
      queueOrder: 1,
      createdAt: now,
      updatedAt: now,
    );

    await _fs.importBundle(
      uid: uid,
      bands: [band],
      players: [akerfeldt, akesson],
      songs: [song],
      sections: [solo3, rhythm],
      sessions: const [],
    );
  }
}
