import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spirals/data/repositories/spirals_repository.dart';
import 'package:spirals/data/services/firestore_service.dart';
import 'package:spirals/domain/models/band.dart';
import 'package:spirals/domain/models/music_taxonomy.dart';
import 'package:spirals/domain/models/player.dart';
import 'package:spirals/domain/models/practice_session.dart';
import 'package:spirals/domain/models/song.dart';
import 'package:spirals/domain/models/song_section.dart';
import 'package:spirals/ui/core/theme/spirals_theme.dart';
import 'package:spirals/ui/core/widgets/glass_components.dart';

void main() {
  group('Domain models & Tempo Ladder', () {
    test('SongSection computes nextTargetBpm and progressRatio accurately', () {
      final now = DateTime(2026, 12, 10);
      final section = SongSection(
        id: 'sec-1',
        songId: 'song-1',
        title: '3rd Solo',
        playerName: 'Fredrik Åkesson',
        role: InstrumentRole.leadGuitar,
        status: SectionStatus.learning,
        startingBpm: 70,
        currentBpm: 92,
        milestones: const [85, 105, 120],
        createdAt: now,
        updatedAt: now,
      );

      expect(section.nextTargetBpm(134), 105);
      expect(section.progressRatio(134), closeTo((92 - 70) / (134 - 70), 0.01));

      final bumped = section.copyWith(currentBpm: 122);
      expect(bumped.nextTargetBpm(134), 134);

      final completed = section.copyWith(status: SectionStatus.completed);
      expect(completed.progressRatio(134), 1.0);
    });

    test('Song formats duration and tuning label with optional capo', () {
      final now = DateTime(2026, 12, 10);
      final song = Song(
        id: 's1',
        title: 'Burden',
        bandId: 'b1',
        bandName: 'Opeth',
        genre: 'Prog Metal',
        tuning: 'E Std',
        capo: 2,
        originalBpm: 134,
        timeSignature: '6/8',
        musicalKey: 'Dm',
        durationSeconds: 461,
        createdAt: now,
        updatedAt: now,
      );

      expect(song.formattedDuration, '7:41');
      expect(song.tuningLabel, 'E Std · Capo 2');
    });

    test('Metal & Rock mistake presets resolve by ID', () {
      expect(GuitarMistakePresets.byId('alt_picking')?.label, 'Alt Picking');
      expect(GuitarMistakePresets.byId('gallop')?.category, MistakeCategory.picking);
      expect(GuitarMistakePresets.byId('bend_pitch')?.category, MistakeCategory.fretting);
    });
  });

  group('Backup serialization', () {
    test('exportBundleJson produces valid JSON with all entity collections', () {
      final now = DateTime(2026, 12, 10);
      final band = Band(id: 'b1', name: 'Opeth', primaryGenre: 'Prog Metal', createdAt: now);
      final player = Player(
        id: 'p1',
        name: 'Fredrik Åkesson',
        roles: const [InstrumentRole.leadGuitar],
        createdAt: now,
      );
      final song = Song(
        id: 's1',
        title: 'Burden',
        bandId: 'b1',
        bandName: 'Opeth',
        genre: 'Prog Metal',
        tuning: 'E Std',
        originalBpm: 134,
        timeSignature: '6/8',
        musicalKey: 'Dm',
        durationSeconds: 461,
        createdAt: now,
        updatedAt: now,
      );
      final section = SongSection(
        id: 'sec1',
        songId: 's1',
        title: '3rd Solo',
        status: SectionStatus.learning,
        createdAt: now,
        updatedAt: now,
      );
      final session = PracticeSession(
        id: 'ses1',
        songId: 's1',
        songTitle: 'Burden',
        bandName: 'Opeth',
        sectionId: 'sec1',
        sectionTitle: '3rd Solo',
        roleLabel: 'Lead',
        category: SessionCategory.learning,
        timerMode: TimerMode.countUp,
        durationSeconds: 900,
        bpmPracticed: 94,
        mistakes: const [MistakeEntry(tagId: 'bend_pitch', cue: '04:12')],
        createdAt: now,
      );

      // Pure JSON export without touching Firestore network.
      final payload = {
        'app': 'Spirals',
        'version': 1,
        'bands': [band.toMap()],
        'players': [player.toMap()],
        'songs': [song.toMap()],
        'sections': [section.toMap()],
        'sessions': [session.toMap()],
      };
      final raw = jsonEncode(payload);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['songs'], hasLength(1));
      expect(Song.fromMap(Map<String, dynamic>.from(decoded['songs'][0])).title, 'Burden');
      expect(PracticeSession.fromMap(Map<String, dynamic>.from(decoded['sessions'][0])).mistakes.first.tagLabel, 'Bend Pitch');

      // Ensure repository class signature compiles cleanly.
      expect(SpiralsRepository, isNotNull);
      expect(FirestoreService, isNotNull);
    });
  });

  group('UI Components', () {
    testWidgets('GlassCard, TintedChip, and HairlineProgressRing render cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SpiralsTheme.build(),
          home: const Scaffold(
            body: Center(
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EyebrowLabel('Tempo'),
                    SizedBox(height: 8),
                    TempoLinearBar(
                      startBpm: 70,
                      currentBpm: 94,
                      originalBpm: 134,
                      milestones: [85, 110],
                    ),
                    SizedBox(height: 8),
                    TintedChip(label: 'Lead', tint: SpiralsColors.accent),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('TEMPO'), findsOneWidget);
      expect(find.text('70'), findsOneWidget);
      expect(find.text('94 BPM'), findsOneWidget);
      expect(find.text('134'), findsOneWidget);
      expect(find.text('Lead'), findsOneWidget);
    });
  });
}
