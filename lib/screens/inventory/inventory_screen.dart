// lib/screens/inventory/inventory_screen.dart
import 'package:material_ui/material_ui.dart';
import '../laptops/laptops_screen.dart';
import '../network_devices/network_devices_screen.dart';
import '../mifis/mifis_screen.dart';
import '../access_points/access_points_screen.dart';
import '../printers/printers_screen.dart';
import '../electronics/electronics_screen.dart';
import '../others/other_devices_screen.dart';
import '../../services/company_service.dart';
import '../../widgets/common_widgets.dart';

class InventoryScreen extends StatefulWidget {
  final ValueNotifier<int>? categoryNotifier;
  const InventoryScreen({super.key, this.categoryNotifier});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 7,
    vsync: this,
    initialIndex: widget.categoryNotifier?.value ?? 0,
  );

  static const _labels = [
    'Laptops',
    'Routers',
    'MiFis',
    'Access points',
    'Printers',
    'Electronics',
    'Others',
  ];

  void _onExternalCategoryChanged() {
    final target = widget.categoryNotifier?.value ?? 0;
    if (mounted && _tabs.index != target && target >= 0 && target < _tabs.length) {
      _tabs.animateTo(target);
      setState(() {});
    }
  }

  void _onTabChanged() {
    if (mounted && !_tabs.indexIsChanging) {
      if (widget.categoryNotifier != null && widget.categoryNotifier!.value != _tabs.index) {
        widget.categoryNotifier!.value = _tabs.index;
      }
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    widget.categoryNotifier?.addListener(_onExternalCategoryChanged);
    _tabs.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    widget.categoryNotifier?.removeListener(_onExternalCategoryChanged);
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CompanyService(),
      builder: (context, _) {
        final company = CompanyService().name;
        final title = _labels[_tabs.index];
        final subtitle = company.isNotEmpty ? '$company · Inventory' : 'Hardware inventory';

        return Scaffold(
          appBar: TechnicalAppBar(
            automaticallyImplyLeading: false,
            titleSpacing: 16,
            title: title,
            subtitle: subtitle,
          ),
          body: TabBarView(
            controller: _tabs,
            children: const [
              LaptopsScreen(),
              NetworkDevicesScreen(),
              MiFisScreen(),
              AccessPointsScreen(),
              PrintersScreen(),
              ElectronicsScreen(),
              OtherDevicesScreen(),
            ],
          ),
        );
      },
    );
  }
}
