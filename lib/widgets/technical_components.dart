// lib/widgets/technical_components.dart
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/employee.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'app_text_field.dart';

/// Compact 2-column hardware/directory tile built on the zero-slop monochrome system.
class TechnicalGridCard extends StatelessWidget {
  final String tag;
  final String title;
  final String? spec;
  final String? secondarySpec;
  final String? footer;
  final Widget? footerTrailing;
  final Color? statusDotColor;
  final String? statusLabel;
  final bool selected;
  final bool selectionMode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TechnicalGridCard({
    super.key,
    required this.tag,
    required this.title,
    this.spec,
    this.secondarySpec,
    this.footer,
    this.footerTrailing,
    this.statusDotColor,
    this.statusLabel,
    this.selected = false,
    this.selectionMode = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return AnimatedContainer(
      duration: kTechnicalFast,
      curve: kTechnicalCurve,
      decoration: BoxDecoration(
        color: selected ? p.raised : p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? p.primaryFill : p.hairline,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.raised,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: p.hairline, width: 1),
                          ),
                          child: Text(
                            tag.isEmpty ? '—' : tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: credentialFont(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (selectionMode)
                      AnimatedContainer(
                        duration: kTechnicalFast,
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: selected ? p.primaryFill : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: selected ? p.primaryFill : p.textMuted,
                            width: 1.2,
                          ),
                        ),
                        child: selected
                            ? Icon(Icons.check_rounded, size: 11, color: p.primaryOnFill)
                            : null,
                      )
                    else if (statusDotColor != null)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusDotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: p.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (spec != null && spec!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          spec!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: credentialFont(fontSize: 11, color: p.textMuted),
                        ),
                      ],
                      if (secondarySpec != null && secondarySpec!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          secondarySpec!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: credentialFont(fontSize: 10.5, color: p.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                if ((footer != null && footer!.isNotEmpty) || footerTrailing != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: p.hairline, width: 1)),
                    ),
                    child: Row(
                      children: [
                        if (footer != null && footer!.isNotEmpty)
                          Expanded(
                            child: Text(
                              footer!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                            ),
                          ),
                        if (footerTrailing != null) footerTrailing!,
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Key-value datasheet row used inside [showTechnicalInspectorSheet].
class TechnicalSpecRow extends StatelessWidget {
  final String label;
  final String value;
  final bool monospace;
  final bool copyable;
  final Color? valueColor;

  const TechnicalSpecRow({
    super.key,
    required this.label,
    required this.value,
    this.monospace = false,
    this.copyable = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }
    final p = TechnicalPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: Text(label, style: TextStyle(fontSize: 12.5, color: p.textMuted)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: monospace
                  ? credentialFont(
                      fontSize: 12.5,
                      color: valueColor ?? p.textPrimary,
                      fontWeight: FontWeight.w500,
                    )
                  : TextStyle(
                      fontSize: 13,
                      color: valueColor ?? p.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
            ),
          ),
          if (copyable) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                AppHaptics.tap(context, HapticStrength.light);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copied'), duration: const Duration(seconds: 2)),
                );
              },
              child: Icon(Icons.copy_rounded, size: 15, color: p.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Revealable secret row with 30s auto-obscure & 60s clipboard auto-clear.
class TechnicalSecretRow extends StatefulWidget {
  final String label;
  final String secret;
  final Duration obscureAfter;
  final Duration clearClipboardAfter;
  final bool initiallyRevealed;
  final bool showActions;

  const TechnicalSecretRow({
    super.key,
    required this.label,
    required this.secret,
    this.obscureAfter = const Duration(seconds: 30),
    this.clearClipboardAfter = const Duration(seconds: 60),
    this.initiallyRevealed = false,
    this.showActions = true,
  });

  @override
  State<TechnicalSecretRow> createState() => _TechnicalSecretRowState();
}

class _TechnicalSecretRowState extends State<TechnicalSecretRow> {
  late bool _revealed = widget.initiallyRevealed;
  Timer? _obscureTimer;
  static Timer? _clipboardTimer;

  @override
  void dispose() {
    _obscureTimer?.cancel();
    super.dispose();
  }

  void _toggleReveal() {
    setState(() => _revealed = !_revealed);
    _obscureTimer?.cancel();
    if (_revealed) {
      _obscureTimer = Timer(widget.obscureAfter, () {
        if (mounted) {
          setState(() => _revealed = false);
        }
      });
    }
  }

  void _copy() {
    final text = widget.secret;
    if (text.isEmpty) {
      return;
    }
    Clipboard.setData(ClipboardData(text: text));
    AppHaptics.tap(context, HapticStrength.light);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.label} copied (clears in ${widget.clearClipboardAfter.inSeconds}s)'),
        duration: const Duration(seconds: 2),
      ),
    );
    _clipboardTimer?.cancel();
    _clipboardTimer = Timer(widget.clearClipboardAfter, () async {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current?.text == text) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.secret.isEmpty) {
      return const SizedBox.shrink();
    }
    final p = TechnicalPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.hairline, width: 1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(widget.label, style: TextStyle(fontSize: 12.5, color: p.textMuted)),
          ),
          Expanded(
            child: Text(
              _revealed ? widget.secret : '••••••••',
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: credentialFont(fontSize: 12.5, color: p.textPrimary),
            ),
          ),
          if (widget.showActions) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _toggleReveal,
              child: Icon(
                _revealed ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 16,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _copy,
              child: Icon(Icons.copy_rounded, size: 15, color: p.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Action descriptor for [showTechnicalInspectorSheet].
class TechnicalInspectorAction {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool isDestructive;

  const TechnicalInspectorAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDestructive = false,
  });
}

/// Standardized monochrome detail inspector bottom sheet.
Future<T?> showTechnicalInspectorSheet<T>({
  required BuildContext context,
  String? tag,
  required String title,
  String? subtitle,
  Color? statusDotColor,
  String? statusLabel,
  required List<Widget> rows,
  List<TechnicalInspectorAction> actions = const [],
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TechnicalPalette.of(context).card,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final p = TechnicalPalette.of(ctx);
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((tag != null && tag.isNotEmpty) ||
                            (statusLabel != null && statusLabel.isNotEmpty))
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (tag != null && tag.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: p.raised,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(color: p.hairline),
                                  ),
                                  child: Text(
                                    tag,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: credentialFont(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              if (statusLabel != null && statusLabel.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (statusDotColor != null) ...[
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: statusDotColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                    ],
                                    Flexible(
                                      child: Text(
                                        statusLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: p.textSecondary),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        const SizedBox(height: 6),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(fontSize: 12.5, color: p.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20, color: p.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: p.hairline),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: rows,
                  ),
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 16),
                if (actions.length <= 3)
                  Row(
                    children: [
                      for (int i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: _InspectorActionButton(action: actions[i])),
                      ],
                    ],
                  )
                else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int row = 0; row < actions.length; row += 2) ...[
                        if (row > 0) const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _InspectorActionButton(action: actions[row])),
                            if (row + 1 < actions.length) ...[
                              const SizedBox(width: 8),
                              Expanded(child: _InspectorActionButton(action: actions[row + 1])),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _InspectorActionButton extends StatelessWidget {
  final TechnicalInspectorAction action;
  const _InspectorActionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final bg = action.isPrimary ? p.primaryFill : p.raised;
    final fg = action.isPrimary
        ? p.primaryOnFill
        : (action.isDestructive ? p.negative : p.textPrimary);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: action.onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: action.isPrimary ? null : Border.all(color: p.hairline, width: 1),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (action.icon != null) ...[
                Icon(action.icon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-anchored sub-tabs bar (supports scrollable 7-category strip or equal segmented tabs).
class TechnicalBottomSlotBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool scrollable;

  const TechnicalBottomSlotBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    final inner = scrollable
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < labels.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _slotTab(p, labels[i], i == selectedIndex, () {
                    AppHaptics.tap(context, HapticStrength.selection);
                    onChanged(i);
                  }, expanded: false),
                ],
              ],
            ),
          )
        : Row(
            children: [
              for (int i = 0; i < labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: _slotTab(p, labels[i], i == selectedIndex, () {
                    AppHaptics.tap(context, HapticStrength.selection);
                    onChanged(i);
                  }, expanded: true),
                ),
              ],
            ],
          );

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: p.hairlineStrong, width: 1),
        boxShadow: p.floatingShadow,
      ),
      child: inner,
    );
  }

  Widget _slotTab(
    TechnicalPalette p,
    String label,
    bool active,
    VoidCallback onTap, {
    required bool expanded,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: kTechnicalFast,
        curve: kTechnicalCurve,
        height: 36,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 8 : 12),
        decoration: BoxDecoration(
          color: active ? p.primaryFill : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: active ? p.primaryOnFill : p.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Floating bottom thumb-zone search bar with trailing QR scanner shortcut (used on Dashboard).
class TechnicalThumbSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final VoidCallback? onScanTap;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool readOnly;
  final bool autofocus;

  const TechnicalThumbSearchBar({
    super.key,
    required this.controller,
    this.focusNode,
    this.hint = 'Search assets, serials, IPs',
    this.onScanTap,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: p.hairlineStrong, width: 1),
        boxShadow: p.floatingShadow,
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: p.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              readOnly: readOnly,
              autofocus: autofocus,
              onTap: onTap,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              keyboardType: TextInputType.text,
              autofillHints: null,
              enableIMEPersonalizedLearning: false,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 13.5, color: p.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, val, __) {
              if (val.text.isNotEmpty) {
                return GestureDetector(
                  onTap: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded, size: 17, color: p.textMuted),
                  ),
                );
              }
              if (onScanTap != null) {
                return GestureDetector(
                  onTap: onScanTap,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.qr_code_scanner_rounded, size: 18, color: p.textPrimary),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }
}

/// Flat 18-segment monochrome horizontal capacity bar.
class TechnicalCapacityBar extends StatelessWidget {
  final int value;
  final int total;
  final int segments;
  final double height;

  const TechnicalCapacityBar({
    super.key,
    required this.value,
    required this.total,
    this.segments = 18,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final ratio = total <= 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    final filled = (ratio * segments).round();

    return Row(
      children: [
        for (int i = 0; i < segments; i++) ...[
          if (i > 0) const SizedBox(width: 2.5),
          Expanded(
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: i < filled ? p.barActive : p.barMuted,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Chronological operations timeline entry with left monospace date rail.
class TechnicalTimelineItem extends StatelessWidget {
  final String dateLabel;
  final String title;
  final String subtitle;
  final Color dotColor;
  final bool showConnector;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool selectionMode;

  const TechnicalTimelineItem({
    super.key,
    required this.dateLabel,
    required this.title,
    required this.subtitle,
    required this.dotColor,
    this.showConnector = true,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.selectionMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                dateLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: credentialFont(fontSize: 11, color: p.textMuted),
              ),
            ),
          ),
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 13),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.only(top: 4),
                      color: p.hairline,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: selected ? p.raised : p.card,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? p.primaryFill : p.hairline,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5, color: p.textMuted),
                              ),
                            ],
                          ),
                        ),
                        if (selectionMode) ...[
                          const SizedBox(width: 8),
                          AnimatedContainer(
                            duration: kTechnicalFast,
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: selected ? p.primaryFill : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: selected ? p.primaryFill : p.textMuted,
                                width: 1.3,
                              ),
                            ),
                            child: selected
                                ? Icon(Icons.check_rounded, size: 12, color: p.primaryOnFill)
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom bottom-sheet calendar picker matching Inspector sheet styling.
Future<DateTime?> showTechnicalDatePickerSheet({
  required BuildContext context,
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = 'Select date',
}) {
  DateTime selected = DateTime(initialDate.year, initialDate.month, initialDate.day);
  final minDate = firstDate ?? DateTime(2020);
  final maxDate = lastDate ?? DateTime(2035);
  FocusManager.instance.primaryFocus?.unfocus();

  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TechnicalPalette.of(context).card,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final p = TechnicalPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      DateFormat('yyyy-MM-dd').format(selected),
                      style: credentialFont(fontSize: 12.5, color: p.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CalendarDatePicker(
                  initialDate: selected.isBefore(minDate)
                      ? minDate
                      : (selected.isAfter(maxDate) ? maxDate : selected),
                  firstDate: minDate,
                  lastDate: maxDate,
                  onDateChanged: (d) => setS(() => selected = d),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, selected),
                        child: const Text('Select'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Custom bottom-sheet date range picker matching Inspector sheet styling.
Future<DateTimeRange?> showTechnicalDateRangePickerSheet({
  required BuildContext context,
  DateTimeRange? initialRange,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = 'Select date range',
}) async {
  final start = await showTechnicalDatePickerSheet(
    context: context,
    initialDate: initialRange?.start ?? DateTime.now(),
    firstDate: firstDate,
    lastDate: lastDate,
    title: '$title — Start',
  );
  if (start == null || !context.mounted) {
    return null;
  }
  final endInit = (initialRange?.end != null && !initialRange!.end.isBefore(start))
      ? initialRange.end
      : start;
  final end = await showTechnicalDatePickerSheet(
    context: context,
    initialDate: endInit,
    firstDate: start,
    lastDate: lastDate,
    title: '$title — End',
  );
  if (end == null) {
    return null;
  }
  return DateTimeRange(start: start, end: end);
}

/// Custom bottom-sheet wheel time picker matching Inspector sheet styling.
Future<TimeOfDay?> showTechnicalTimeWheelSheet({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = 'Select time',
}) {
  int hour = initialTime.hour;
  int minute = initialTime.minute;
  final hourCtrl = FixedExtentScrollController(initialItem: hour);
  final minCtrl = FixedExtentScrollController(initialItem: minute);
  FocusManager.instance.primaryFocus?.unfocus();

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: TechnicalPalette.of(context).card,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final p = TechnicalPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
                      style: credentialFont(fontSize: 14, color: p.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.raised,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.hairline),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 80,
                            child: ListWheelScrollView.useDelegate(
                              controller: hourCtrl,
                              itemExtent: 40,
                              physics: const FixedExtentScrollPhysics(),
                              onSelectedItemChanged: (v) => setS(() => hour = v),
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: 24,
                                builder: (_, i) => Center(
                                  child: Text(
                                    i.toString().padLeft(2, '0'),
                                    style: credentialFont(
                                      fontSize: 18,
                                      fontWeight: i == hour ? FontWeight.w500 : FontWeight.w400,
                                      color: i == hour ? p.textPrimary : p.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(':', style: credentialFont(fontSize: 18, color: p.textSecondary)),
                          SizedBox(
                            width: 80,
                            child: ListWheelScrollView.useDelegate(
                              controller: minCtrl,
                              itemExtent: 40,
                              physics: const FixedExtentScrollPhysics(),
                              onSelectedItemChanged: (v) => setS(() => minute = v),
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: 60,
                                builder: (_, i) => Center(
                                  child: Text(
                                    i.toString().padLeft(2, '0'),
                                    style: credentialFont(
                                      fontSize: 18,
                                      fontWeight: i == minute ? FontWeight.w500 : FontWeight.w400,
                                      color: i == minute ? p.textPrimary : p.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, TimeOfDay(hour: hour, minute: minute)),
                        child: const Text('Set time'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  ).whenComplete(() {
    hourCtrl.dispose();
    minCtrl.dispose();
  });
}


// ═══════════════════════════════════════════════════════════════════════════
// UNIFIED REUSABLE TECHNICAL UI BLOCKS
// ═══════════════════════════════════════════════════════════════════════════

/// Edge-to-edge minimal top header respecting system status bar padding.
class TechnicalHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final EdgeInsetsGeometry? padding;

  const TechnicalHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.titleWidget,
    this.actions,
    this.leading,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final topPadding = MediaQuery.of(context).padding.top;

    return Padding(
      padding: padding ??
          EdgeInsets.only(
            top: topPadding + 14,
            left: 16,
            right: 16,
            bottom: 10,
          ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                titleWidget ??
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 20,
                            letterSpacing: -0.2,
                            color: p.textPrimary,
                          ),
                    ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}

/// Unified monochrome AppBar with consistent title, optional subtitle, and action spacing.
class TechnicalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? titleWidget;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final double? titleSpacing;

  const TechnicalAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.titleWidget,
    this.leading,
    this.actions,
    this.bottom,
    this.automaticallyImplyLeading = true,
    this.titleSpacing,
  });

  @override
  Size get preferredSize => Size.fromHeight(
      kToolbarHeight +
      (bottom?.preferredSize.height ?? 0.0) +
      (subtitle != null && subtitle!.isNotEmpty ? 6.0 : 0.0));

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final defaultSpacing = (leading == null && !automaticallyImplyLeading)
        ? 16.0
        : NavigationToolbar.kMiddleSpacing;

    return AppBar(
      automaticallyImplyLeading: automaticallyImplyLeading,
      titleSpacing: titleSpacing ?? defaultSpacing,
      leading: leading,
      title: titleWidget ??
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 18,
                      letterSpacing: 0,
                      color: p.textPrimary,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: p.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
      actions: actions != null
          ? [
              for (int i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                actions![i],
              ],
              const SizedBox(width: 12),
            ]
          : null,
      bottom: bottom,
    );
  }
}

/// Compact monochrome squircle icon button for headers and toolbars.
class TechnicalIconButton extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final VoidCallback? onPressed;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? color;
  final Color? iconColor;
  final double size;

  const TechnicalIconButton({
    super.key,
    this.icon,
    this.child,
    this.onPressed,
    this.onTap,
    this.tooltip,
    this.color,
    this.iconColor,
    this.size = 36,
  }) : assert(icon != null || child != null);

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final action = onPressed ?? onTap;
    final effectiveSize = size == 40 ? 36.0 : size;

    Widget btn = Material(
      color: color ?? p.raised,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action,
        child: Container(
          width: effectiveSize,
          height: effectiveSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.hairline, width: 1),
          ),
          alignment: Alignment.center,
          child: child ??
              Icon(
                icon,
                size: effectiveSize * 0.5,
                color: iconColor ?? p.textSecondary,
              ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Toolbar action button with active monochrome fill state.
class TechnicalActionButton extends StatelessWidget {
  final IconData icon;
  final String? tooltip;
  final VoidCallback onTap;
  final bool isActive;
  final double size;

  const TechnicalActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.isActive = false,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final effectiveSize = size == 48 ? 40.0 : size;

    Widget btn = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: effectiveSize,
        width: effectiveSize,
        decoration: BoxDecoration(
          color: isActive ? p.primaryFill : p.raised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isActive ? p.primaryFill : p.hairline),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 18,
          color: isActive ? p.primaryOnFill : p.textSecondary,
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Monochrome segmented control for inline 2–3 option switches (e.g., Active | History).
class TechnicalSegmentedControl<T> extends StatelessWidget {
  final List<TechnicalSegmentItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onValueChanged;

  const TechnicalSegmentedControl({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onValueChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline, width: 1),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selectedValue;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                if (!isSelected) {
                  AppHaptics.tap(context, HapticStrength.selection);
                  onValueChanged(item.value);
                }
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: kTechnicalFast,
                curve: kTechnicalCurve,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: BoxDecoration(
                  color: isSelected ? p.primaryFill : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (item.icon != null) ...[
                      Icon(
                        item.icon,
                        size: 15,
                        color: isSelected ? p.primaryOnFill : p.textMuted,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? p.primaryOnFill : p.textSecondary,
                        ),
                      ),
                    ),
                    if (item.badge != null && item.badge!.isNotEmpty) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? p.primaryOnFill.withValues(alpha: 0.16)
                              : p.card,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.badge!,
                          style: credentialFont(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: isSelected ? p.primaryOnFill : p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class TechnicalSegmentItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final String? badge;

  const TechnicalSegmentItem({
    required this.value,
    required this.label,
    this.icon,
    this.badge,
  });
}

/// Unified monochrome container card for forms, detail sections, hero summaries, and grouped ledgers.
class TechnicalSectionCard extends StatelessWidget {
  final Widget? child;
  final List<Widget>? children;
  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool showDividers;

  const TechnicalSectionCard({
    super.key,
    this.child,
    this.children,
    this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.only(bottom: 6),
    this.borderRadius = 14,
    this.onTap,
    this.showDividers = false,
  }) : assert(child != null || children != null);

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    final bodyChildren = <Widget>[];
    if (title != null) {
      bodyChildren.add(
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: p.textSecondary),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.textMuted,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
      bodyChildren.add(const SizedBox(height: 10));
    }

    if (child != null) {
      bodyChildren.add(child!);
    } else if (children != null) {
      if (showDividers && children!.length > 1) {
        for (int i = 0; i < children!.length; i++) {
          if (i > 0) {
            bodyChildren.add(Divider(height: 1, color: p.hairline));
          }
          bodyChildren.add(children![i]);
        }
      } else {
        bodyChildren.addAll(children!);
      }
    }

    final inner = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: bodyChildren,
      ),
    );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(borderRadius),
                onTap: onTap,
                child: inner,
              ),
            )
          : inner,
    );
  }
}

/// Compact monochrome row card for form pickers, lists, and secondary detail items.
class TechnicalListTile extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? margin;

  const TechnicalListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Container(
      margin: margin ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        color: selected ? p.raised : p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? p.primaryFill : p.hairline,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                if (selected) ...[
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: p.primaryFill,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.check_rounded, size: 14, color: p.primaryOnFill),
                  ),
                  const SizedBox(width: 12),
                ] else if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: p.textPrimary,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact monochrome metric summary tile.
class TechnicalMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color? statusDotColor;
  final VoidCallback? onTap;

  const TechnicalMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.statusDotColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.hairline, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 15, color: p.textMuted),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ),
                    if (statusDotColor != null)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusDotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: credentialFont(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Monochrome squircle FAB for standalone pushed secondary screens.
class TechnicalFab extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String? tooltip;
  final double size;

  const TechnicalFab({
    super.key,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    this.tooltip,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    Widget btn = Material(
      color: p.primaryFill,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: p.floatingShadow,
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: p.primaryOnFill, size: 22),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Monochrome extended pill FAB for standalone pushed screens.
class TechnicalExtendedFab extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  const TechnicalExtendedFab({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Material(
      color: p.primaryFill,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: p.floatingShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: p.primaryOnFill, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: p.primaryOnFill,
                  fontWeight: FontWeight.w500,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Monochrome filter pill matching the zero-slop technical system.
class TechnicalFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final VoidCallback? onDeleted;

  const TechnicalFilterPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: kTechnicalFast,
        curve: kTechnicalCurve,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.primaryFill : p.raised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? p.primaryFill : p.hairline,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? p.primaryOnFill : p.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected ? p.primaryOnFill : p.textSecondary,
              ),
            ),
            if (onDeleted != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onDeleted,
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: selected ? p.primaryOnFill : p.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Horizontal scrollable bar of [TechnicalFilterPill] items.
class TechnicalFilterBar extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  const TechnicalFilterBar({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: padding,
        scrollDirection: Axis.horizontal,
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => Center(child: children[i]),
      ),
    );
  }
}

/// Uniform standalone top search bar for non-multi-select screens (Activity Feed, LAN Scanner, etc.).
class TechnicalSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool noPadding;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;

  const TechnicalSearchBar({
    super.key,
    required this.controller,
    this.hint = 'Search...',
    this.noPadding = false,
    this.onChanged,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final bar = Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.raised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.hairline, width: 1),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 17, color: p.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    autofocus: false,
                    keyboardType: TextInputType.text,
                    autofillHints: null,
                    enableIMEPersonalizedLearning: false,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: TextStyle(fontSize: 13.5, color: p.textPrimary),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: hint,
                      hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, val, __) => val.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            controller.clear();
                            onChanged?.call('');
                          },
                          child: Icon(Icons.close_rounded, size: 16, color: p.textMuted),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
    if (noPadding) {
      return bar;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: bar,
    );
  }
}

/// Standardized monochrome modal bottom sheet helper.
Future<T?> showTechnicalBottomSheet<T>({
  required BuildContext context,
  required Widget child,
  String? title,
  String? subtitle,
  bool isScrollControlled = true,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  final p = TechnicalPalette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: p.card,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            if (title != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 17,
                              color: p.textPrimary,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.textMuted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, size: 20, color: p.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            ],
            Flexible(child: SingleChildScrollView(child: child)),
          ],
        ),
      ),
    ),
  );
}

/// Result returned from [showTechnicalEmployeePicker].
class TechnicalEmployeeSelection {
  final Employee? employee;
  final bool cleared;
  const TechnicalEmployeeSelection({this.employee, this.cleared = false});
}

/// Reusable searchable employee picker modal built on [showTechnicalBottomSheet].
Future<TechnicalEmployeeSelection?> showTechnicalEmployeePicker({
  required BuildContext context,
  required List<Employee> employees,
  int? selectedEmployeeId,
  String? selectedEmployeeName,
  String title = 'Select Employee',
  String? subtitle,
  bool allowNone = false,
}) async {
  final searchCtrl = TextEditingController();
  List<Employee> filtered = List.from(employees);

  final result = await showTechnicalBottomSheet<TechnicalEmployeeSelection>(
    context: context,
    title: title,
    subtitle: subtitle,
    child: StatefulBuilder(
      builder: (ctx, setModalState) {
        final p = TechnicalPalette.of(ctx);
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                controller: searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Search employee name or phone...',
                  prefixIcon: Icon(Icons.search_rounded),
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onChanged: (q) {
                  final query = q.toLowerCase().trim();
                  setModalState(() {
                    filtered = employees.where((e) {
                      return e.name.toLowerCase().contains(query) ||
                          e.phoneNumber.toLowerCase().contains(query);
                    }).toList();
                  });
                },
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                ),
                child: (filtered.isEmpty && !allowNone)
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No matching employees found.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length + (allowNone ? 1 : 0),
                        separatorBuilder: (_, __) => Divider(height: 1, color: p.hairline),
                        itemBuilder: (_, i) {
                          if (allowNone && i == 0) {
                            final isNoneSel = selectedEmployeeId == null &&
                                (selectedEmployeeName == null ||
                                    selectedEmployeeName.isEmpty);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              leading: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: p.raised,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(color: p.hairline),
                                ),
                                child: Icon(
                                  Icons.person_off_outlined,
                                  size: 16,
                                  color: p.textMuted,
                                ),
                              ),
                              title: Text(
                                'None (Unlinked)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                  color: p.textPrimary,
                                ),
                              ),
                              trailing: isNoneSel
                                  ? Icon(Icons.check_rounded, size: 18, color: p.primaryFill)
                                  : null,
                              onTap: () => Navigator.pop(
                                ctx,
                                const TechnicalEmployeeSelection(cleared: true),
                              ),
                            );
                          }
                          final emp = filtered[allowNone ? i - 1 : i];
                          final isSel = (selectedEmployeeId != null &&
                                  emp.id == selectedEmployeeId) ||
                              (selectedEmployeeId == null &&
                                  selectedEmployeeName != null &&
                                  selectedEmployeeName.isNotEmpty &&
                                  emp.name == selectedEmployeeName);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            leading: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: p.raised,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: p.hairline),
                              ),
                              child: Icon(
                                Icons.badge_outlined,
                                size: 16,
                                color: p.textSecondary,
                              ),
                            ),
                            title: Text(
                              emp.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                                color: p.textPrimary,
                              ),
                            ),
                            subtitle: emp.phoneNumber.isNotEmpty
                                ? Text(
                                    emp.phoneNumber,
                                    style: credentialFont(fontSize: 11.5, color: p.textMuted),
                                  )
                                : null,
                            trailing: isSel
                                ? Icon(Icons.check_rounded, size: 18, color: p.primaryFill)
                                : null,
                            onTap: () => Navigator.pop(
                              ctx,
                              TechnicalEmployeeSelection(employee: emp),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Future.delayed(const Duration(milliseconds: 350), searchCtrl.dispose);
  return result;
}
