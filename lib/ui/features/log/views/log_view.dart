import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/music_taxonomy.dart';
import '../../../../domain/models/practice_session.dart';
import '../../../core/state/spirals_store.dart';
import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';

class LogView extends StatelessWidget {
  const LogView({super.key, required this.store});

  final SpiralsStore store;

  Future<void> _showSettingsSheet(BuildContext context) {
    final importCtrl = TextEditingController();
    return showGlassBottomSheet(
      context: context,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const EyebrowLabel('Account & Sync'),
            const SizedBox(height: 8),
            GlassCard(
              radius: 16,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.cloud_upload,
                    size: 18,
                    color: SpiralsColors.sage,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      store.user?.email ?? 'Signed in',
                      style: Theme.of(ctx).textTheme.bodyLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await store.signOut();
                    },
                    child: const Text(
                      'Sign Out',
                      style: TextStyle(color: SpiralsColors.rose),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const EyebrowLabel('JSON Backup'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final json = store.exportBackupJson();
                await Clipboard.setData(ClipboardData(text: json));
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Backup JSON copied')),
                  );
                }
              },
              icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 15),
              label: const Text('Copy Backup JSON'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SpiralsColors.textPrimary,
                side: const BorderSide(
                  color: SpiralsColors.hairlineStrong,
                  width: 0.6,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: importCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Paste Backup JSON to import',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () async {
                final raw = importCtrl.text.trim();
                if (raw.isEmpty) return;
                try {
                  final count = await store.importBackupJson(raw);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Imported $count songs')),
                    );
                  }
                } catch (_) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invalid JSON')),
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: SpiralsColors.accent,
                foregroundColor: SpiralsColors.canvas,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Import JSON'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final sessions = store.sessions;
        final hotspots = store.mistakeFrequencyForSong(null).entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              sliver: SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const EyebrowLabel('Telemetry'),
                              const SizedBox(height: 4),
                              Text(
                                'Log',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                          HairlineIconButton(
                            icon: CupertinoIcons.gear,
                            tooltip: 'Account & Backup',
                            onTap: () => _showSettingsSheet(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: GlassCard(
                              radius: 18,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const EyebrowLabel(
                                    'Learning',
                                    color: SpiralsColors.accent,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    formatCompactDuration(
                                      store.totalLearningSeconds,
                                    ),
                                    style: SpiralsTheme.monoMetric(
                                      size: 22,
                                      color: SpiralsColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlassCard(
                              radius: 18,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const EyebrowLabel(
                                    'Repertoire',
                                    color: SpiralsColors.sage,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    formatCompactDuration(
                                      store.totalPracticeSeconds,
                                    ),
                                    style: SpiralsTheme.monoMetric(
                                      size: 22,
                                      color: SpiralsColors.sage,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hotspots.isNotEmpty) ...[
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 6, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: EyebrowLabel('Mistake Hotspots'),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final h in hotspots.take(8))
                        TintedChip(
                          label:
                              '${GuitarMistakePresets.byId(h.key)?.label ?? h.key} · ${h.value}',
                          tint: SpiralsColors.rose,
                          compact: true,
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
              sliver: SliverToBoxAdapter(child: EyebrowLabel('Sessions')),
            ),
            if (sessions.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: MinimalEmptyState(
                    icon: CupertinoIcons.waveform_path_ecg,
                    title: 'No sessions logged yet',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.separated(
                  itemCount: sessions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _SessionCard(session: sessions[i]),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 128)),
          ],
        );
      },
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session});

  final PracticeSession session;

  @override
  Widget build(BuildContext context) {
    final isRep = session.category == SessionCategory.practice;
    final tint = isRep ? SpiralsColors.sage : SpiralsColors.accent;

    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.sectionTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${session.songTitle} · ${session.bandName}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Text(
                formatCompactDuration(session.durationSeconds),
                style: SpiralsTheme.monoMetric(size: 15, color: tint),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TintedChip(
                label: session.category.label,
                tint: tint,
                compact: true,
              ),
              TintedChip(
                label: '${session.bpmPracticed} BPM',
                tint: SpiralsColors.slateBlue,
                compact: true,
              ),
              if (session.bumpedToBpm != null)
                TintedChip(
                  label: '↑ ${session.bumpedToBpm}',
                  tint: SpiralsColors.sage,
                  compact: true,
                ),
              for (final m in session.mistakes)
                TintedChip(
                  label: m.cue != null ? '${m.tagLabel} (${m.cue})' : m.tagLabel,
                  tint: SpiralsColors.rose,
                  compact: true,
                ),
            ],
          ),
          if (session.mistakes.any((m) => m.note != null)) ...[
            const SizedBox(height: 8),
            Text(
              session.mistakes
                  .where((m) => m.note != null)
                  .map((m) => m.note!)
                  .join(' · '),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
