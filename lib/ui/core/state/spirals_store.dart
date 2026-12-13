import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/spirals_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../domain/models/band.dart';
import '../../../domain/models/music_taxonomy.dart';
import '../../../domain/models/player.dart';
import '../../../domain/models/practice_session.dart';
import '../../../domain/models/song.dart';
import '../../../domain/models/song_section.dart';
import 'timer_persistence_stub.dart'
    if (dart.library.js_interop) 'timer_persistence_web.dart';

class LineupDraft {
  LineupDraft({
    this.playerId,
    required this.playerName,
    required this.role,
    this.customRole,
  });

  final String? playerId;
  final String playerName;
  final InstrumentRole role;
  final String? customRole;
}

class SectionDraft {
  SectionDraft({
    this.id,
    required this.title,
    this.isFullSong = false,
    this.playerName,
    this.role = InstrumentRole.leadGuitar,
    this.customRole,
    this.markForLearning = false,
    this.startingBpm,
    this.milestones = const [],
  });

  final String? id;
  final String title;
  final bool isFullSong;
  final String? playerName;
  final InstrumentRole role;
  final String? customRole;
  final bool markForLearning;
  final int? startingBpm;
  final List<int> milestones;
}

/// Central reactive ViewModel/Store coordinating Auth, Firestore sync, and wall-clock Studio timer.
class SpiralsStore extends ChangeNotifier with WidgetsBindingObserver {
  SpiralsStore({
    required AuthService authService,
    required SpiralsRepository repository,
  })  : _auth = authService,
        _repo = repository {
    WidgetsBinding.instance.addObserver(this);
    _restoreTimerState();
    _authSub = _auth.authStateChanges.listen(_onAuthChanged);
  }

  final AuthService _auth;
  final SpiralsRepository _repo;
  static const _uuid = Uuid();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<Band>>? _bandsSub;
  StreamSubscription<List<Player>>? _playersSub;
  StreamSubscription<List<Song>>? _songsSub;
  StreamSubscription<List<SongSection>>? _sectionsSub;
  StreamSubscription<List<PracticeSession>>? _sessionsSub;

  User? _user;
  User? get user => _user;
  bool get isSignedIn => _user != null;

  bool _isBootstrapping = true;
  bool get isBootstrapping => _isBootstrapping;

  String? _syncError;
  String? get syncError => _syncError;

  List<Band> _bands = const [];
  List<Player> _players = const [];
  List<Song> _songs = const [];
  List<SongSection> _sections = const [];
  List<PracticeSession> _sessions = const [];

  List<Band> get bands => _bands;
  List<Player> get players => _players;
  List<Song> get songs => _songs;
  List<SongSection> get sections => _sections;
  List<PracticeSession> get sessions => _sessions;

  // --- Wall-Clock Persistent Studio Timer State ---
  String? _studioSectionId;
  String? get studioSectionId => _studioSectionId;

  TimerMode _timerMode = TimerMode.countUp;
  TimerMode get timerMode => _timerMode;

  int _countdownTargetSeconds = 15 * 60;
  int get countdownTargetSeconds => _countdownTargetSeconds;

  int _accumulatedSeconds = 0;
  DateTime? _runStartedAt;
  bool _isTimerRunning = false;
  bool get isTimerRunning => _isTimerRunning;

  Timer? _ticker;

  /// Always computes elapsed seconds from wall-clock timestamp so locking phone never loses time.
  int get elapsedSeconds {
    if (!_isTimerRunning || _runStartedAt == null) {
      return _accumulatedSeconds;
    }
    final delta = DateTime.now().difference(_runStartedAt!).inSeconds;
    final total = _accumulatedSeconds + (delta > 0 ? delta : 0);
    if (_timerMode == TimerMode.countDown && total >= _countdownTargetSeconds) {
      return _countdownTargetSeconds;
    }
    return total;
  }

  int get displayTimerSeconds {
    if (_timerMode == TimerMode.countUp) return elapsedSeconds;
    final left = _countdownTargetSeconds - elapsedSeconds;
    return left > 0 ? left : 0;
  }

  bool get isCountdownComplete =>
      _timerMode == TimerMode.countDown &&
      _countdownTargetSeconds > 0 &&
      elapsedSeconds >= _countdownTargetSeconds;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isTimerRunning) {
      if (isCountdownComplete) {
        pauseTimer();
      } else {
        notifyListeners();
      }
    }
  }

  void _restoreTimerState() {
    final saved = loadPersistedTimerState();
    if (saved == null) return;
    _studioSectionId = saved['sectionId'] as String?;
    _timerMode = TimerMode.fromId(saved['timerMode'] as String?);
    _countdownTargetSeconds =
        (saved['countdownTargetSeconds'] as num?)?.toInt() ?? 15 * 60;
    _accumulatedSeconds =
        (saved['accumulatedSeconds'] as num?)?.toInt() ?? 0;
    final startedMs = (saved['runStartedAtMs'] as num?)?.toInt();
    final wasRunning = saved['isRunning'] as bool? ?? false;

    if (wasRunning && startedMs != null) {
      _runStartedAt = DateTime.fromMillisecondsSinceEpoch(startedMs);
      _isTimerRunning = true;
      if (isCountdownComplete) {
        _accumulatedSeconds = _countdownTargetSeconds;
        _runStartedAt = null;
        _isTimerRunning = false;
        _persistTimerState();
      } else {
        _ensureTicker();
      }
    }
  }

  void _persistTimerState() {
    savePersistedTimerState({
      'sectionId': _studioSectionId,
      'timerMode': _timerMode.id,
      'countdownTargetSeconds': _countdownTargetSeconds,
      'accumulatedSeconds': _accumulatedSeconds,
      'runStartedAtMs': _runStartedAt?.millisecondsSinceEpoch,
      'isRunning': _isTimerRunning,
    });
  }

  void _ensureTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isCountdownComplete) {
        pauseTimer();
      } else {
        notifyListeners();
      }
    });
  }

  void _onAuthChanged(User? user) {
    _user = user;
    _isBootstrapping = false;
    _syncError = null;
    _cancelDataStreams();

    if (user == null) {
      _bands = const [];
      _players = const [];
      _songs = const [];
      _sections = const [];
      _sessions = const [];
      resetTimer();
      notifyListeners();
      return;
    }

    final uid = user.uid;
    _bandsSub = _repo.watchBands(uid).listen(
      (data) {
        _bands = data;
        notifyListeners();
      },
      onError: _handleStreamError,
    );
    _playersSub = _repo.watchPlayers(uid).listen(
      (data) {
        _players = data;
        notifyListeners();
      },
      onError: _handleStreamError,
    );
    _songsSub = _repo.watchSongs(uid).listen(
      (data) {
        _songs = data;
        notifyListeners();
      },
      onError: _handleStreamError,
    );
    _sectionsSub = _repo.watchSections(uid).listen(
      (data) {
        _sections = data;
        if (_studioSectionId == null && learningQueue.isNotEmpty) {
          _studioSectionId = learningQueue.first.id;
        }
        notifyListeners();
      },
      onError: _handleStreamError,
    );
    _sessionsSub = _repo.watchSessions(uid).listen(
      (data) {
        _sessions = data;
        notifyListeners();
      },
      onError: _handleStreamError,
    );

    notifyListeners();
  }

  void _handleStreamError(Object error) {
    _syncError = error.toString();
    notifyListeners();
  }

  void _cancelDataStreams() {
    _bandsSub?.cancel();
    _playersSub?.cancel();
    _songsSub?.cancel();
    _sectionsSub?.cancel();
    _sessionsSub?.cancel();
  }

  // --- Computed Domain Queries ---

  /// Queued sections not yet started learning.
  List<SongSection> get catalogedSections =>
      _sections.where((s) => s.status == SectionStatus.cataloged).toList();

  /// Active learning sections ordered by user priority.
  List<SongSection> get learningQueue {
    final active = _sections
        .where((s) => s.status == SectionStatus.learning)
        .toList()
      ..sort((a, b) => a.queueOrder.compareTo(b.queueOrder));
    return active;
  }

  List<SongSection> get pausedSections =>
      _sections.where((s) => s.status == SectionStatus.paused).toList();

  List<SongSection> get repertoireSections =>
      _sections.where((s) => s.status == SectionStatus.completed).toList();

  /// Only genres previously entered & saved by the user.
  List<String> get savedGenres {
    final set = <String>{};
    for (final s in _songs) {
      final g = s.genre.trim();
      if (g.isNotEmpty) set.add(g);
    }
    return set.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Song? songById(String id) {
    for (final s in _songs) {
      if (s.id == id) return s;
    }
    return null;
  }

  Band? bandById(String id) {
    for (final b in _bands) {
      if (b.id == id) return b;
    }
    return null;
  }

  Player? playerById(String id) {
    for (final p in _players) {
      if (p.id == id) return p;
    }
    return null;
  }

  SongSection? sectionById(String? id) {
    if (id == null) return null;
    for (final s in _sections) {
      if (s.id == id) return s;
    }
    return null;
  }

  SongSection? get activeStudioSection =>
      sectionById(_studioSectionId) ??
      (learningQueue.isNotEmpty
          ? learningQueue.first
          : (_repertoireFallback()));

  SongSection? _repertoireFallback() =>
      repertoireSections.isNotEmpty ? repertoireSections.first : null;

  List<SongSection> sectionsForSong(String songId) {
    final list = _sections.where((s) => s.songId == songId).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  List<Song> songsForBand(String bandId) =>
      _songs.where((s) => s.bandId == bandId).toList();

  List<Song> songsForPlayer(String playerId) {
    return _songs
        .where((s) => s.lineup.any((entry) => entry.playerId == playerId))
        .toList();
  }

  List<SongSection> sectionsForPlayer(String playerId) =>
      _sections.where((s) => s.playerId == playerId).toList();

  int get totalLearningSeconds =>
      _sections.fold(0, (sum, s) => sum + s.learningSeconds);

  int get totalPracticeSeconds =>
      _sections.fold(0, (sum, s) => sum + s.practiceSeconds);

  Map<String, int> mistakeFrequencyForSong(String? songId) {
    final counts = <String, int>{};
    for (final ses in _sessions) {
      if (songId != null && ses.songId != songId) continue;
      for (final m in ses.mistakes) {
        counts[m.tagId] = (counts[m.tagId] ?? 0) + 1;
      }
    }
    return counts;
  }

  // --- Timer Controls ---

  void selectStudioSection(String sectionId) {
    if (_studioSectionId == sectionId) return;
    resetTimer();
    _studioSectionId = sectionId;
    _persistTimerState();
    notifyListeners();
  }

  void setTimerMode(TimerMode mode) {
    if (_isTimerRunning) return;
    _timerMode = mode;
    _accumulatedSeconds = 0;
    _runStartedAt = null;
    _persistTimerState();
    notifyListeners();
  }

  void setCountdownSeconds(int seconds) {
    if (_isTimerRunning) return;
    _countdownTargetSeconds = seconds.clamp(10, 360 * 60);
    _accumulatedSeconds = 0;
    _runStartedAt = null;
    _persistTimerState();
    notifyListeners();
  }

  void toggleTimer() {
    if (_isTimerRunning) {
      pauseTimer();
    } else {
      startTimer();
    }
  }

  void startTimer() {
    if (_isTimerRunning) return;
    if (_timerMode == TimerMode.countDown &&
        _accumulatedSeconds >= _countdownTargetSeconds) {
      _accumulatedSeconds = 0;
    }
    _runStartedAt = DateTime.now();
    _isTimerRunning = true;
    _ensureTicker();
    _persistTimerState();
    notifyListeners();
  }

  void pauseTimer() {
    if (_isTimerRunning && _runStartedAt != null) {
      _accumulatedSeconds = elapsedSeconds;
    }
    _isTimerRunning = false;
    _runStartedAt = null;
    _ticker?.cancel();
    _ticker = null;
    _persistTimerState();
    notifyListeners();
  }

  void resetTimer() {
    _isTimerRunning = false;
    _runStartedAt = null;
    _accumulatedSeconds = 0;
    _ticker?.cancel();
    _ticker = null;
    _persistTimerState();
    notifyListeners();
  }

  // --- Auth Commands ---

  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmail(email: email, password: password);

  Future<void> registerWithEmail(String email, String password) =>
      _auth.registerWithEmail(email: email, password: password);

  Future<void> signInWithGoogle() => _auth.signInWithGoogle();

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email);

  Future<void> signOut() => _auth.signOut();

  // --- CRUD Commands ---

  Future<Song> createOrUpdateSong({
    String? existingSongId,
    required String title,
    required String bandName,
    required String genre,
    required String tuning,
    required int originalBpm,
    required String timeSignature,
    required String musicalKey,
    required int durationSeconds,
    required List<LineupDraft> lineupDrafts,
    List<SectionDraft> sectionDrafts = const [],
    ReferenceLinks links = const ReferenceLinks(),
    String? notes,
  }) async {
    final uid = _user!.uid;
    final now = DateTime.now();

    final band = await _repo.resolveOrCreateBand(
      uid: uid,
      bandName: bandName,
      existingBands: _bands,
      genre: genre,
    );

    final resolvedLineup = <SongLineupEntry>[];
    final localPlayerCache = [..._players];
    for (final draft in lineupDrafts) {
      if (draft.playerName.trim().isEmpty) continue;
      final player = await _repo.resolveOrCreatePlayer(
        uid: uid,
        playerName: draft.playerName,
        role: draft.role,
        existingPlayers: localPlayerCache,
      );
      if (!localPlayerCache.any((p) => p.id == player.id)) {
        localPlayerCache.add(player);
      }
      resolvedLineup.add(
        SongLineupEntry(
          playerId: player.id,
          playerName: player.name,
          role: draft.role,
          customRole: draft.customRole,
        ),
      );
    }

    final existing = existingSongId != null ? songById(existingSongId) : null;
    final songId = existing?.id ?? _uuid.v4();

    final song = Song(
      id: songId,
      title: title.trim(),
      bandId: band.id,
      bandName: band.name,
      genre: genre.trim(),
      tuning: tuning.trim().isEmpty ? 'E Std' : tuning.trim(),
      capo: 0,
      originalBpm: originalBpm,
      timeSignature: timeSignature.trim().isEmpty ? '4/4' : timeSignature.trim(),
      musicalKey: musicalKey.trim().isEmpty ? 'Am' : musicalKey.trim(),
      durationSeconds: durationSeconds,
      lineup: resolvedLineup,
      links: links,
      notes: notes?.trim().isEmpty ?? true ? null : notes?.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await _repo.saveSong(uid, song);

    if (sectionDrafts.isNotEmpty) {
      var nextOrder = learningQueue.length;
      final toSave = <SongSection>[];
      for (final sec in sectionDrafts) {
        final matchedPlayer = resolvedLineup.firstWhere(
          (l) =>
              sec.playerName != null &&
              l.playerName.toLowerCase() == sec.playerName!.toLowerCase(),
          orElse: () => resolvedLineup.isNotEmpty
              ? resolvedLineup.first
              : SongLineupEntry(
                  playerId: '',
                  playerName: sec.playerName ?? '',
                  role: sec.role,
                ),
        );

        final existingSec = sec.id != null ? sectionById(sec.id) : null;
        if (existingSec != null) {
          final startBpm = sec.startingBpm ?? existingSec.startingBpm;
          toSave.add(
            existingSec.copyWith(
              title: sec.title.trim(),
              isFullSong: sec.isFullSong,
              playerId:
                  matchedPlayer.playerId.isEmpty ? null : matchedPlayer.playerId,
              playerName: matchedPlayer.playerName.isEmpty
                  ? null
                  : matchedPlayer.playerName,
              role: sec.role,
              customRole: sec.customRole,
              startingBpm: startBpm,
              milestones: sec.milestones,
              updatedAt: now,
            ),
          );
        } else {
          final startBpm = sec.markForLearning
              ? (sec.startingBpm ?? (originalBpm * 0.65).round())
              : sec.startingBpm;
          toSave.add(
            SongSection(
              id: _uuid.v4(),
              songId: songId,
              title: sec.title.trim(),
              isFullSong: sec.isFullSong,
              playerId:
                  matchedPlayer.playerId.isEmpty ? null : matchedPlayer.playerId,
              playerName: matchedPlayer.playerName.isEmpty
                  ? null
                  : matchedPlayer.playerName,
              role: sec.role,
              customRole: sec.customRole,
              status: sec.markForLearning
                  ? SectionStatus.learning
                  : SectionStatus.cataloged,
              queueOrder: sec.markForLearning ? nextOrder++ : 999,
              startingBpm: startBpm,
              currentBpm: sec.markForLearning ? startBpm : null,
              milestones: sec.milestones,
              createdAt: now,
              updatedAt: now,
            ),
          );
        }
      }
      await _repo.saveSectionsBatch(uid, toSave);
    }

    return song;
  }

  Future<SongSection> addSection({
    required Song song,
    required String title,
    bool isFullSong = false,
    String? playerId,
    String? playerName,
    required InstrumentRole role,
    String? customRole,
    bool startLearning = false,
    int? startingBpm,
    List<int> milestones = const [],
  }) async {
    final uid = _user!.uid;
    final now = DateTime.now();
    final start = startLearning
        ? (startingBpm ?? (song.originalBpm * 0.65).round())
        : startingBpm;

    final section = SongSection(
      id: _uuid.v4(),
      songId: song.id,
      title: title.trim(),
      isFullSong: isFullSong,
      playerId: playerId,
      playerName: playerName,
      role: role,
      customRole: customRole,
      status: startLearning ? SectionStatus.learning : SectionStatus.cataloged,
      queueOrder: startLearning ? learningQueue.length : 999,
      startingBpm: start,
      currentBpm: startLearning ? start : null,
      milestones: milestones,
      createdAt: now,
      updatedAt: now,
    );

    await _repo.saveSection(uid, section);
    return section;
  }

  Future<void> setSectionStatus(
    SongSection section,
    SectionStatus status, {
    int? startingBpm,
    List<int>? milestones,
  }) async {
    final uid = _user!.uid;
    final song = songById(section.songId);
    final orig = song?.originalBpm ?? 120;
    final now = DateTime.now();

    var nextStart = section.startingBpm;
    var nextCurrent = section.currentBpm;
    var nextOrder = section.queueOrder;

    if (status == SectionStatus.learning) {
      nextStart ??= startingBpm ?? (orig * 0.65).round();
      nextCurrent ??= nextStart;
      if (section.status != SectionStatus.learning) {
        nextOrder = learningQueue.length;
      }
    } else if (status == SectionStatus.completed) {
      nextCurrent = orig;
    }

    final updated = section.copyWith(
      status: status,
      queueOrder: nextOrder,
      startingBpm: nextStart,
      currentBpm: nextCurrent,
      milestones: milestones ?? section.milestones,
      updatedAt: now,
    );
    await _repo.saveSection(uid, updated);
  }

  Future<void> updateCurrentBpm({
    required SongSection section,
    required int currentBpm,
  }) async {
    final uid = _user!.uid;
    final updated = section.copyWith(
      currentBpm: currentBpm,
      updatedAt: DateTime.now(),
    );
    await _repo.saveSection(uid, updated);
  }

  Future<void> updateSectionTempos({
    required SongSection section,
    required int startingBpm,
    required int currentBpm,
    required List<int> milestones,
  }) async {
    final uid = _user!.uid;
    final cleaned = milestones.toSet().toList()..sort();
    final updated = section.copyWith(
      startingBpm: startingBpm,
      currentBpm: currentBpm,
      milestones: cleaned,
      updatedAt: DateTime.now(),
    );
    await _repo.saveSection(uid, updated);
  }

  Future<void> reorderLearningQueue(int oldIndex, int newIndex) async {
    final uid = _user!.uid;
    final list = [...learningQueue];
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);

    final now = DateTime.now();
    final updated = <SongSection>[];
    for (var i = 0; i < list.length; i++) {
      if (list[i].queueOrder != i) {
        updated.add(list[i].copyWith(queueOrder: i, updatedAt: now));
      }
    }
    _sections = [
      for (final s in _sections)
        updated.firstWhere((u) => u.id == s.id, orElse: () => s),
    ];
    notifyListeners();
    await _repo.saveSectionsBatch(uid, updated);
  }

  Future<void> commitSession({
    required SongSection section,
    required Song song,
    required int durationSeconds,
    required TimerMode timerMode,
    int? targetSeconds,
    required int bpmPracticed,
    List<MistakeEntry> mistakes = const [],
    int? bumpToBpm,
    bool markCompleted = false,
  }) async {
    final uid = _user!.uid;
    final now = DateTime.now();

    final category = section.status == SectionStatus.completed
        ? SessionCategory.practice
        : SessionCategory.learning;

    final session = PracticeSession(
      id: _uuid.v4(),
      songId: song.id,
      songTitle: song.title,
      bandName: song.bandName,
      sectionId: section.id,
      sectionTitle: section.title,
      playerName: section.playerName,
      roleLabel: section.displayRole,
      category: category,
      timerMode: timerMode,
      durationSeconds: durationSeconds,
      targetSeconds: targetSeconds,
      bpmPracticed: bpmPracticed,
      mistakes: mistakes,
      bumpedToBpm: bumpToBpm,
      createdAt: now,
    );

    final nextLearning = category == SessionCategory.learning
        ? section.learningSeconds + durationSeconds
        : section.learningSeconds;
    final nextPractice = category == SessionCategory.practice
        ? section.practiceSeconds + durationSeconds
        : section.practiceSeconds;

    final nextStatus = markCompleted ? SectionStatus.completed : section.status;
    final nextBpm = markCompleted
        ? song.originalBpm
        : (bumpToBpm ?? section.currentBpm ?? bpmPracticed);

    final updatedSection = section.copyWith(
      status: nextStatus,
      currentBpm: nextBpm,
      learningSeconds: nextLearning,
      practiceSeconds: nextPractice,
      lastPracticedAt: now,
      updatedAt: now,
    );

    await _repo.addSession(uid, session);
    await _repo.saveSection(uid, updatedSection);
    resetTimer();
  }

  Future<void> deleteSong(String songId) async {
    final uid = _user!.uid;
    final secIds = sectionsForSong(songId).map((s) => s.id).toList();
    if (_studioSectionId != null && secIds.contains(_studioSectionId)) {
      _studioSectionId = null;
      resetTimer();
    }
    await _repo.deleteSong(uid, songId, secIds);
  }

  Future<void> deleteSection(String sectionId) async {
    final uid = _user!.uid;
    if (_studioSectionId == sectionId) {
      _studioSectionId = null;
      resetTimer();
    }
    await _repo.deleteSection(uid, sectionId);
  }

  Future<void> seedSampleSong() => _repo.seedSampleSong(_user!.uid);

  String exportBackupJson() => _repo.exportBundleJson(
        bands: _bands,
        players: _players,
        songs: _songs,
        sections: _sections,
        sessions: _sessions,
      );

  Future<int> importBackupJson(String json) =>
      _repo.importBundleJson(_user!.uid, json);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _authSub?.cancel();
    _cancelDataStreams();
    super.dispose();
  }
}
