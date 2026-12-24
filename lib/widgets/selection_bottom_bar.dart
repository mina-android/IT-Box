// lib/widgets/selection_bottom_bar.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../screens/home_screen.dart' show HomeShellScope;
import '../theme/app_theme.dart';

/// Unified monochrome selection action bar.
/// Replaces the top search bar smoothly when items are selected so it never
/// collides with the bottom 2-layer floating dock.
class SelectionBottomBar extends StatelessWidget {
  final int selectedCount;
  final int? totalCount;
  final VoidCallback onDelete;
  final VoidCallback onClose;
  final VoidCallback? onSelectAll;
  final VoidCallback? onDeselectAll;
  final String? actionLabel;
  final List<Widget>? leadingActions;
  final List<Widget>? trailingActions;

  const SelectionBottomBar({
    super.key,
    required this.selectedCount,
    this.totalCount,
    required this.onDelete,
    required this.onClose,
    this.onSelectAll,
    this.onDeselectAll,
    this.actionLabel,
    this.leadingActions,
    this.trailingActions,
  });

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final allSelected =
        totalCount != null && totalCount! > 0 && selectedCount >= totalCount!;

    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairlineStrong, width: 1),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.close_rounded, size: 19, color: p.textSecondary),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            onPressed: onClose,
            tooltip: 'Clear selection',
          ),
          const SizedBox(width: 4),
          Text(
            '$selectedCount selected',
            style: credentialFont(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: p.textPrimary,
            ),
          ),
          if (onSelectAll != null &&
              onDeselectAll != null &&
              totalCount != null) ...[
            const SizedBox(width: 4),
            TextButton(
              onPressed: allSelected ? onDeselectAll : onSelectAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                allSelected ? 'None' : 'All',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
            ),
          ],
          if (leadingActions != null) ...leadingActions!,
          const Spacer(),
          if (trailingActions != null) ...trailingActions!,
          FilledButton(
            onPressed: selectedCount > 0 ? onDelete : null,
            style: FilledButton.styleFrom(
              backgroundColor: p.negative,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              actionLabel ?? 'Delete',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uniform always-visible top search bar that smoothly morphs into
/// [SelectionBottomBar] when [selectionActive] is true.
///
/// Automatically intercepts system swipe-back when selection is active
/// (both for standalone pushed routes via [PopScope] and embedded Home tabs
/// via [HomeShellScope]) so pressing Back clears selection instead of leaving.
class TechnicalSearchSelectionBar extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final bool selectionActive;
  final int selectedCount;
  final int totalCount;
  final VoidCallback onClearSelection;
  final VoidCallback onDeleteSelected;
  final VoidCallback? onSelectAll;
  final VoidCallback? onDeselectAll;
  final List<Widget>? trailingActions;
  final Widget? searchTrailing;

  const TechnicalSearchSelectionBar({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.selectionActive = false,
    this.selectedCount = 0,
    this.totalCount = 0,
    required this.onClearSelection,
    required this.onDeleteSelected,
    this.onSelectAll,
    this.onDeselectAll,
    this.trailingActions,
    this.searchTrailing,
  });

  @override
  State<TechnicalSearchSelectionBar> createState() =>
      _TechnicalSearchSelectionBarState();
}

class _TechnicalSearchSelectionBarState
    extends State<TechnicalSearchSelectionBar> {
  void _syncShellSelection(HomeShellScope? scope) {
    if (scope?.setSelectionState == null) {
      return;
    }
    final active = widget.selectionActive;
    final onClear = widget.onClearSelection;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      scope!.setSelectionState!(active, active ? onClear : null);
    });
  }

  @override
  void didUpdateWidget(TechnicalSearchSelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectionActive && !oldWidget.selectionActive) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final shellScope = HomeShellScope.maybeOf(context);
    final isEmbedded = shellScope != null && shellScope.bottomInset > 0;

    if (isEmbedded) {
      _syncShellSelection(shellScope);
    }

    final bar = SizedBox(
      height: 52,
      child: AnimatedSwitcher(
        duration: kTechnicalFast,
        switchInCurve: kTechnicalCurve,
        switchOutCurve: kTechnicalCurve,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        child: widget.selectionActive
            ? SelectionBottomBar(
                key: const ValueKey('sel_bar'),
                selectedCount: widget.selectedCount,
                totalCount: widget.totalCount,
                onDelete: widget.onDeleteSelected,
                onClose: widget.onClearSelection,
                onSelectAll: widget.onSelectAll,
                onDeselectAll: widget.onDeselectAll,
                trailingActions: widget.trailingActions,
              )
            : Padding(
                key: const ValueKey('search_bar'),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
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
                                controller: widget.controller,
                                onChanged: widget.onChanged,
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
                                  hintText: widget.hint,
                                  hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: widget.controller,
                              builder: (_, val, __) => val.text.isNotEmpty
                                  ? GestureDetector(
                                      onTap: () {
                                        widget.controller.clear();
                                        widget.onChanged?.call('');
                                      },
                                      child: Icon(Icons.close_rounded, size: 16, color: p.textMuted),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.searchTrailing != null) ...[
                      const SizedBox(width: 8),
                      widget.searchTrailing!,
                    ],
                  ],
                ),
              ),
      ),
    );

    if (isEmbedded) {
      return bar;
    }

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: !keyboardOpen && !widget.selectionActive,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        if (keyboardOpen) {
          FocusManager.instance.primaryFocus?.unfocus();
          SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
          return;
        }
        if (widget.selectionActive) {
          widget.onClearSelection();
        }
      },
      child: bar,
    );
  }
}
