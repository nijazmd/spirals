import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/band.dart';
import '../../domain/models/player.dart';
import '../../domain/models/practice_session.dart';
import '../../domain/models/song.dart';
import '../../domain/models/song_section.dart';

/// Stateless Cloud Firestore data access layer scoped per signed-in user.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _bands(String uid) =>
      _userDoc(uid).collection('bands');

  CollectionReference<Map<String, dynamic>> _players(String uid) =>
      _userDoc(uid).collection('players');

  CollectionReference<Map<String, dynamic>> _songs(String uid) =>
      _userDoc(uid).collection('songs');

  CollectionReference<Map<String, dynamic>> _sections(String uid) =>
      _userDoc(uid).collection('sections');

  CollectionReference<Map<String, dynamic>> _sessions(String uid) =>
      _userDoc(uid).collection('sessions');

  Stream<List<Band>> watchBands(String uid) {
    return _bands(uid).orderBy('name').snapshots().map(
          (snap) => snap.docs.map((d) => Band.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Player>> watchPlayers(String uid) {
    return _players(uid).orderBy('name').snapshots().map(
          (snap) => snap.docs.map((d) => Player.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Song>> watchSongs(String uid) {
    return _songs(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Song.fromMap(d.data())).toList());
  }

  Stream<List<SongSection>> watchSections(String uid) {
    return _sections(uid).snapshots().map(
          (snap) =>
              snap.docs.map((d) => SongSection.fromMap(d.data())).toList(),
        );
  }

  Stream<List<PracticeSession>> watchSessions(String uid) {
    return _sessions(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => PracticeSession.fromMap(d.data())).toList(),
        );
  }

  Future<void> upsertBand(String uid, Band band) =>
      _bands(uid).doc(band.id).set(band.toMap(), SetOptions(merge: true));

  Future<void> upsertPlayer(String uid, Player player) =>
      _players(uid).doc(player.id).set(player.toMap(), SetOptions(merge: true));

  Future<void> upsertSong(String uid, Song song) =>
      _songs(uid).doc(song.id).set(song.toMap(), SetOptions(merge: true));

  Future<void> upsertSection(String uid, SongSection section) =>
      _sections(uid).doc(section.id).set(section.toMap(), SetOptions(merge: true));

  Future<void> upsertSectionsBatch(String uid, List<SongSection> sections) async {
    if (sections.isEmpty) return;
    final batch = _db.batch();
    for (final s in sections) {
      batch.set(_sections(uid).doc(s.id), s.toMap(), SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> addSession(String uid, PracticeSession session) =>
      _sessions(uid).doc(session.id).set(session.toMap());

  Future<void> deleteSongCascade(
    String uid,
    String songId,
    List<String> sectionIds,
  ) async {
    final batch = _db.batch();
    batch.delete(_songs(uid).doc(songId));
    for (final sid in sectionIds) {
      batch.delete(_sections(uid).doc(sid));
    }
    await batch.commit();
  }

  Future<void> deleteSection(String uid, String sectionId) =>
      _sections(uid).doc(sectionId).delete();

  Future<void> importBundle({
    required String uid,
    required List<Band> bands,
    required List<Player> players,
    required List<Song> songs,
    required List<SongSection> sections,
    required List<PracticeSession> sessions,
  }) async {
    // Firestore batches allow up to 500 operations per commit.
    final ops = <void Function(WriteBatch)>[
      for (final b in bands)
        (batch) =>
            batch.set(_bands(uid).doc(b.id), b.toMap(), SetOptions(merge: true)),
      for (final p in players)
        (batch) => batch.set(
            _players(uid).doc(p.id), p.toMap(), SetOptions(merge: true)),
      for (final s in songs)
        (batch) =>
            batch.set(_songs(uid).doc(s.id), s.toMap(), SetOptions(merge: true)),
      for (final sec in sections)
        (batch) => batch.set(
            _sections(uid).doc(sec.id), sec.toMap(), SetOptions(merge: true)),
      for (final ses in sessions)
        (batch) => batch.set(
            _sessions(uid).doc(ses.id), ses.toMap(), SetOptions(merge: true)),
    ];

    const chunkSize = 400;
    for (var i = 0; i < ops.length; i += chunkSize) {
      final batch = _db.batch();
      final end = (i + chunkSize < ops.length) ? i + chunkSize : ops.length;
      for (var j = i; j < end; j++) {
        ops[j](batch);
      }
      await batch.commit();
    }
  }
}
