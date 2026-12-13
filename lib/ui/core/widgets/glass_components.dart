import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spirals_theme.dart';

const String appVersionLabel = 'version 0.0.2';

String formatClock(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final hours = safe ~/ 3600;
  final mins = (safe % 3600) ~/ 60;
  final secs = safe % 60;
  if (hours > 0) {
    return '$hours:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

String formatCompactDuration(int totalSeconds) {
  if (totalSeconds <= 0) return '0m';
  final hours = totalSeconds ~/ 3600;
  final mins = (totalSeconds % 3600) ~/ 60;
  if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
  if (hours > 0) return '${hours}h';
  if (mins > 0) return '${mins}m';
  return '${totalSeconds}s';
}

/// Smoked dark-luxury surface card.
/// Set [enableBlur] to true only on floating overlays/hero panels to keep list scrolling 60fps.
class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color,
    this.borderColor,
    this.onTap,
    this.enableBlur = false,
    this.blurSigma = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool enableBlur;
  final double blurSigma;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.color ??
        (widget.enableBlur
            ? SpiralsColors.glassFill
            : SpiralsColors.surfaceElevated.withValues(alpha: 0.92));

    Widget surface = AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      decoration: BoxDecoration(
        color: _pressed ? SpiralsColors.surfaceInteractive : bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
          color: widget.borderColor ?? SpiralsColors.hairline,
          width: 0.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: widget.padding,
      child: widget.child,
    );

    if (widget.enableBlur) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: widget.blurSigma,
            sigmaY: widget.blurSigma,
          ),
          child: surface,
        ),
      );
    }

    if (widget.onTap == null) return surface;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: surface,
    );
  }
}

/// Uppercase wide-tracked 10px editorial section header.
class EyebrowLabel extends StatelessWidget {
  const EyebrowLabel(
    this.text, {
    super.key,
    this.color,
    this.trailing,
  });

  final String text;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.7,
        color: color ?? SpiralsColors.textMuted,
      ),
    );
    if (trailing == null) return label;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [label, trailing!],
    );
  }
}

/// Subtle tinted chip (~12% fill, ~30% border) for roles, statuses, and tags.
class TintedChip extends StatelessWidget {
  const TintedChip({
    super.key,
    required this.label,
    required this.tint,
    this.icon,
    this.selected = false,
    this.onTap,
    this.compact = false,
  });

  final String label;
  final Color tint;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fill = selected
        ? tint.withValues(alpha: 0.22)
        : SpiralsColors.chipFill(tint);
    final border = selected
        ? tint.withValues(alpha: 0.65)
        : SpiralsColors.chipBorder(tint);

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11 : 13, color: tint),
            SizedBox(width: compact ? 4 : 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.2,
              color: selected ? SpiralsColors.textPrimary : tint,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}

/// Linear tempo progress bar: Starting BPM (left) -> Current BPM fill -> Original BPM (right),
/// with small vertical tick marks for intermediate target milestones.
class TempoLinearBar extends StatelessWidget {
  const TempoLinearBar({
    super.key,
    required this.startBpm,
    required this.currentBpm,
    required this.originalBpm,
    this.milestones = const [],
    this.color = SpiralsColors.accent,
    this.onTapCurrent,
    this.showHeaderRow = true,
  });

  final int startBpm;
  final int currentBpm;
  final int originalBpm;
  final List<int> milestones;
  final Color color;
  final VoidCallback? onTapCurrent;
  final bool showHeaderRow;

  double _ratioFor(int bpm) {
    final span = originalBpm - startBpm;
    if (span <= 0) return currentBpm >= originalBpm ? 1.0 : 0.0;
    return ((bpm - startBpm) / span).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final currentRatio = _ratioFor(currentBpm);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHeaderRow) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$startBpm',
                style: SpiralsTheme.monoMetric(
                  size: 11,
                  color: SpiralsColors.textMuted,
                ),
              ),
              GestureDetector(
                onTap: onTapCurrent,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: color.withValues(alpha: 0.35),
                      width: 0.6,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$currentBpm BPM',
                        style: SpiralsTheme.monoMetric(
                          size: 11,
                          weight: FontWeight.w500,
                          color: color,
                        ),
                      ),
                      if (onTapCurrent != null) ...[
                        const SizedBox(width: 4),
                        Icon(
                          CupertinoIcons.pencil,
                          size: 10,
                          color: color,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Text(
                '$originalBpm',
                style: SpiralsTheme.monoMetric(
                  size: 11,
                  color: SpiralsColors.sage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        SizedBox(
          height: 10,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Base track
                  Container(
                    height: 4,
                    width: width,
                    decoration: BoxDecoration(
                      color: SpiralsColors.hairlineStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  // Filled progress
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    width: width * currentRatio,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  // Milestone tick marks
                  for (final m in milestones)
                    if (m > startBpm && m < originalBpm)
                      Positioned(
                        left: (width * _ratioFor(m) - 1).clamp(0.0, width - 2),
                        child: Container(
                          width: 2,
                          height: 9,
                          decoration: BoxDecoration(
                            color: m <= currentBpm
                                ? SpiralsColors.sage
                                : SpiralsColors.textPrimary.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Delicate hairline progress ring with optional center metric.
class HairlineProgressRing extends StatelessWidget {
  const HairlineProgressRing({
    super.key,
    required this.progress,
    this.size = 46,
    this.strokeWidth = 2.0,
    this.color = SpiralsColors.accent,
    this.trackColor = SpiralsColors.hairlineStrong,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              color: color,
              trackColor: trackColor,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 0.75;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Minimalist rounded glass modal bottom sheet wrapper.
Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (ctx) {
      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
            ),
            decoration: const BoxDecoration(
              color: Color(0xEA121419),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: SpiralsColors.hairlineStrong, width: 0.6),
                left: BorderSide(color: SpiralsColors.hairline, width: 0.5),
                right: BorderSide(color: SpiralsColors.hairline, width: 0.5),
              ),
            ),
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: SpiralsColors.hairlineStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Subtle ambient dark studio backdrop.
class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFF141210),
                  SpiralsColors.canvas,
                  Color(0xFF0A0D0D),
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Minimal empty-state card with optional primary action.
class MinimalEmptyState extends StatelessWidget {
  const MinimalEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 30, color: SpiralsColors.accent),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w400,
                      color: SpiralsColors.textSecondary,
                    ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: SpiralsColors.accent,
                    foregroundColor: SpiralsColors.canvas,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
              if (secondaryLabel != null && onSecondary != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSecondary,
                  style: TextButton.styleFrom(
                    foregroundColor: SpiralsColors.textSecondary,
                  ),
                  child: Text(secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reliable 44x44+ touch-target icon button for iOS PWA & desktop.
class HairlineIconButton extends StatefulWidget {
  const HairlineIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.tint,
    this.borderColor,
    this.fillColor,
    this.size = 44,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? tint;
  final Color? borderColor;
  final Color? fillColor;
  final double size;

  @override
  State<HairlineIconButton> createState() => _HairlineIconButtonState();
}

class _HairlineIconButtonState extends State<HairlineIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: _pressed
              ? SpiralsColors.surfaceInteractive
              : (widget.fillColor ??
                  SpiralsColors.surfaceElevated.withValues(alpha: 0.85)),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: widget.borderColor ?? SpiralsColors.hairlineStrong,
            width: 0.6,
          ),
        ),
        child: Icon(
          widget.icon,
          size: 18,
          color: widget.tint ?? SpiralsColors.textPrimary,
        ),
      ),
    );

    if (widget.tooltip == null) return btn;
    return Tooltip(message: widget.tooltip!, child: btn);
  }
}

/// Icon + tiny value badge for BPM, tuning, meter, key.
class MetaGlyph extends StatelessWidget {
  const MetaGlyph({
    super.key,
    required this.icon,
    required this.value,
    this.color,
  });

  final IconData icon;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? SpiralsColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: SpiralsColors.textMuted),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: c,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

/// Unified MM : SS duration field where the ':' separator cannot be deleted.
class DurationColonInput extends StatelessWidget {
  const DurationColonInput({
    super.key,
    required this.minutesController,
    required this.secondsController,
    this.minHint = '04',
    this.secHint = '30',
    this.autoFocusMinutes = false,
  });

  final TextEditingController minutesController;
  final TextEditingController secondsController;
  final String minHint;
  final String secHint;
  final bool autoFocusMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: SpiralsColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SpiralsColors.hairline, width: 0.6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            CupertinoIcons.clock,
            size: 15,
            color: SpiralsColors.textMuted,
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 46,
            child: TextField(
              controller: minutesController,
              autofocus: autoFocusMinutes,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 3,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: SpiralsTheme.monoMetric(size: 18),
              decoration: InputDecoration(
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: minHint,
                hintStyle: SpiralsTheme.monoMetric(
                  size: 18,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              ':',
              style: SpiralsTheme.monoMetric(
                size: 18,
                color: SpiralsColors.accent,
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: TextField(
              controller: secondsController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 2,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: SpiralsTheme.monoMetric(size: 18),
              decoration: InputDecoration(
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: secHint,
                hintStyle: SpiralsTheme.monoMetric(
                  size: 18,
                  color: SpiralsColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prompts user to type a new Current BPM directly using a numeric keyboard.
Future<int?> showTempoInputDialog({
  required BuildContext context,
  required int initialBpm,
  required int maxBpm,
}) async {
  final ctrl = TextEditingController(text: '$initialBpm');
  final result = await showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: SpiralsColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: SpiralsColors.hairlineStrong, width: 0.6),
      ),
      title: const EyebrowLabel('Current Tempo (BPM)'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.center,
        style: SpiralsTheme.monoMetric(size: 28, color: SpiralsColors.accent),
        decoration: InputDecoration(
          hintText: '$initialBpm',
          suffixText: 'BPM',
        ),
        onSubmitted: (v) {
          final parsed = int.tryParse(v.trim());
          if (parsed != null) {
            Navigator.pop(ctx, parsed.clamp(20, maxBpm));
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(ctrl.text.trim());
            if (parsed == null) return;
            Navigator.pop(ctx, parsed.clamp(20, maxBpm));
          },
          style: FilledButton.styleFrom(
            backgroundColor: SpiralsColors.accent,
            foregroundColor: SpiralsColors.canvas,
          ),
          child: const Text('Set'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return result;
}

/// Prompts user to type custom countdown MM : SS.
Future<int?> showCountdownEditDialog({
  required BuildContext context,
  required int initialSeconds,
}) async {
  final minCtrl = TextEditingController(text: '${initialSeconds ~/ 60}');
  final secCtrl = TextEditingController(
    text: (initialSeconds % 60).toString().padLeft(2, '0'),
  );
  final result = await showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: SpiralsColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: SpiralsColors.hairlineStrong, width: 0.6),
      ),
      title: const EyebrowLabel('Countdown Timer'),
      content: DurationColonInput(
        minutesController: minCtrl,
        secondsController: secCtrl,
        autoFocusMinutes: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final m = int.tryParse(minCtrl.text.trim()) ?? 0;
            final s = (int.tryParse(secCtrl.text.trim()) ?? 0).clamp(0, 59);
            final total = (m * 60) + s;
            if (total <= 0) return;
            Navigator.pop(ctx, total);
          },
          style: FilledButton.styleFrom(
            backgroundColor: SpiralsColors.accent,
            foregroundColor: SpiralsColors.canvas,
          ),
          child: const Text('Set'),
        ),
      ],
    ),
  );
  minCtrl.dispose();
  secCtrl.dispose();
  return result;
}
