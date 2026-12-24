// lib/screens/activity_screen.dart
import 'package:material_ui/material_ui.dart';
import '../widgets/common_widgets.dart';
import 'borrowed/borrowed_screen.dart';
import 'logs/logs_screen.dart';

class ActivityScreen extends StatefulWidget {
  final int initialTab;
  final ValueNotifier<int>? tabNotifier;
  final int? focusItemId;
  final int? focusRequestToken;

  const ActivityScreen({
    super.key,
    this.initialTab = 0,
    this.tabNotifier,
    this.focusItemId,
    this.focusRequestToken,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.tabNotifier?.value ?? widget.initialTab,
  );

  void _onExternalTabChanged() {
    final target = widget.tabNotifier?.value ?? 0;
    if (mounted && _tabs.index != target && target >= 0 && target < _tabs.length) {
      _tabs.animateTo(target);
      setState(() {});
    }
  }

  void _onTabChanged() {
    if (mounted && !_tabs.indexIsChanging) {
      if (widget.tabNotifier != null && widget.tabNotifier!.value != _tabs.index) {
        widget.tabNotifier!.value = _tabs.index;
      }
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    widget.tabNotifier?.addListener(_onExternalTabChanged);
    _tabs.addListener(_onTabChanged);
  }

  @override
  void didUpdateWidget(ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab >= 0 &&
        widget.initialTab < _tabs.length) {
      _tabs.animateTo(widget.initialTab);
    }
  }

  @override
  void dispose() {
    widget.tabNotifier?.removeListener(_onExternalTabChanged);
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBorrows = _tabs.index == 0;
    return Scaffold(
      appBar: TechnicalAppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: isBorrows ? 'Borrows' : 'Tickets',
        subtitle: isBorrows
            ? 'Equipment checkouts & due dates'
            : 'IT support tickets',
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          BorrowedScreen(
            embedded: true,
            initialItemId: isBorrows ? widget.focusItemId : null,
            focusRequestToken: isBorrows ? widget.focusRequestToken : null,
          ),
          LogsScreen(
            embedded: true,
            initialItemId: !isBorrows ? widget.focusItemId : null,
            focusRequestToken: !isBorrows ? widget.focusRequestToken : null,
          ),
        ],
      ),
    );
  }
}
