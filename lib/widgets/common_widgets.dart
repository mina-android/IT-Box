import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
export 'app_text_field.dart';
export 'selection_bottom_bar.dart';
export 'technical_components.dart';
export 'technical_dropdown.dart';

// ── Status Badge ──────────────────────────────────────────────────
class StatusBadge extends StatelessWidget {
  final String status;
  final Color? color;
  const StatusBadge(this.status, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final borrowed = status == 'Borrowed';
    final effectiveColor = color ?? (borrowed ? p.caution : p.positive);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p.hairline, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: effectiveColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Condition Badge ───────────────────────────────────────────────
class ConditionBadge extends StatelessWidget {
  final String condition;
  const ConditionBadge(this.condition, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final dot = switch (condition.toLowerCase()) {
      'good' => p.positive,
      'fair' => p.caution,
      _ => p.negative,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p.hairline, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            condition,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Icon Box ─────────────────────────────────────────────────────
class IconBox extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const IconBox({super.key, required this.icon, this.color, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline, width: 1),
      ),
      child: Icon(icon, color: p.textSecondary, size: size * 0.46),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.hairline, width: 1),
              ),
              child: Icon(
                icon,
                size: 26,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 15,
                color: p.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12.5,
                color: p.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Technical Dialog Helper ───────────────────────────────────────
/// Reusable monochrome dialog matching [TechnicalPalette] surface & hairline tokens.
Future<T?> showTechnicalDialog<T>({
  required BuildContext context,
  required String title,
  Widget? content,
  List<Widget>? actions,
  EdgeInsetsGeometry? contentPadding,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) {
      final p = TechnicalPalette.of(ctx);
      return AlertDialog(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.hairlineStrong, width: 1),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w500,
            color: p.textPrimary,
          ),
        ),
        contentPadding: contentPadding ?? const EdgeInsets.fromLTRB(20, 12, 20, 16),
        content: content,
        actions: actions,
      );
    },
  );
}

// ── Confirm Dialog ────────────────────────────────────────────────
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Delete',
  Color? confirmColor,
}) async {
  final pOuter = TechnicalPalette.of(context);
  final alertColor = confirmColor ?? pOuter.negative;
  FocusManager.instance.primaryFocus?.unfocus();

  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final p = TechnicalPalette.of(ctx);
      return AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.hairlineStrong, width: 1),
        ),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.hairline),
              ),
              child: Icon(Icons.warning_amber_rounded, color: alertColor, size: 24),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 16.5,
                color: p.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(fontSize: 13.5, color: p.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: alertColor,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(confirmText),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
  return result ?? false;
}

// ── Form Section Label ────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: p.textMuted,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

// ── Snackbar helper ───────────────────────────────────────────────
void showSnack(BuildContext context, String message, {bool error = false}) {
  final p = TechnicalPalette.of(context);
  final cleanMsg = message.replaceAll('✓ ', '').replaceAll('!', '').trim();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(
      children: [
        Icon(
          error ? Icons.error_outline_rounded : Icons.check_rounded,
          size: 16,
          color: error ? Colors.white : p.primaryOnFill,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            cleanMsg,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: error ? Colors.white : p.primaryOnFill,
            ),
          ),
        ),
      ],
    ),
    backgroundColor: error ? p.negative : p.primaryFill,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    duration: const Duration(seconds: 2),
  ));
}

Timer? _clipboardClearTimer;

/// Copies sensitive text (e.g. passwords, secrets) and schedules an auto-clear
/// after [clearAfter] duration to prevent clipboard leakage.
void copySensitiveToClipboard(
  BuildContext context,
  String text,
  String label, {
  Duration clearAfter = const Duration(seconds: 60),
}) {
  if (text.isEmpty) {
    return;
  }
  Clipboard.setData(ClipboardData(text: text));
  AppHaptics.tap(context, HapticStrength.light);
  showSnack(context, '$label copied to clipboard (clears in ${clearAfter.inSeconds}s)');

  _clipboardClearTimer?.cancel();
  _clipboardClearTimer = Timer(clearAfter, () async {
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == text) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  });
}

// ── Loading & Motion Utilities ────────────────────────────────────
class ShimmerListLoader extends StatelessWidget {
  const ShimmerListLoader({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class SlideInAndFade extends StatelessWidget {
  final Widget child;
  final int index;
  const SlideInAndFade({super.key, required this.child, required this.index});

  @override
  Widget build(BuildContext context) => child;
}

class ShakeWidget extends StatefulWidget {
  final Widget child;
  const ShakeWidget({super.key, required this.child});

  @override
  State<ShakeWidget> createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _anim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.linear));
  }

  void shake() {
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (ctx, child) => Transform.translate(
        offset: Offset(_anim.value, 0),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Prevents FAB from glitching or jumping across screens during route pop/push transitions.
class SmoothExitFab extends StatelessWidget {
  final Widget child;
  const SmoothExitFab({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final anim = route?.animation;
    if (anim == null) {
      return child;
    }
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        if (anim.status == AnimationStatus.reverse) {
          return const SizedBox.shrink();
        }
        return child;
      },
    );
  }
}
