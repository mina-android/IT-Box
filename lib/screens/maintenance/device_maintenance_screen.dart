// lib/screens/maintenance/device_maintenance_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../database/database_helper.dart';
import '../../services/currency_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'device_maintenance_form_screen.dart';

class DeviceMaintenanceScreen extends StatefulWidget {
  final String deviceType;
  final int deviceId;
  final String deviceName;
  final String deviceNumber;

  const DeviceMaintenanceScreen({
    super.key,
    required this.deviceType,
    required this.deviceId,
    required this.deviceName,
    required this.deviceNumber,
  });

  @override
  State<DeviceMaintenanceScreen> createState() =>
      _DeviceMaintenanceScreenState();
}

class _DeviceMaintenanceScreenState extends State<DeviceMaintenanceScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _db.getMaintenanceLogsForDevice(
      widget.deviceType,
      widget.deviceId,
    );
    if (mounted) {
      setState(() {
        _logs = data;
        _loading = false;
      });
    }
  }

  Future<void> _openAddLogForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DeviceMaintenanceFormScreen(
          deviceType: widget.deviceType,
          deviceId: widget.deviceId,
          deviceName: widget.deviceName,
          deviceNumber: widget.deviceNumber,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _confirmDeleteLog(int id, String details) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Maintenance Record',
      message: 'Delete this maintenance record?\n\n"$details"',
      confirmText: 'Delete',
    );
    if (confirmed && mounted) {
      await _db.deleteMaintenanceLog(id);
      await _load();
    }
  }

  void _showLogDetail(Map<String, dynamic> log) {
    final p = TechnicalPalette.of(context);
    final type = log['service_type'] as String? ?? 'Service';
    final cost = (log['cost'] as num? ?? 0.0).toDouble();
    final details = log['details'] as String? ?? '';
    final by = log['performed_by'] as String? ?? '';
    final date = log['date'] as String? ?? '';
    final isPlanned = (log['is_planned'] as int? ?? 0) == 1;

    showTechnicalInspectorSheet(
      context: context,
      tag: isPlanned ? 'PLANNED' : 'COMPLETED',
      title: type,
      subtitle: date,
      statusDotColor: isPlanned ? p.caution : p.positive,
      statusLabel: CurrencyService().format(cost),
      rows: [
        TechnicalSpecRow(label: 'Date', value: date, monospace: true),
        TechnicalSpecRow(label: 'Cost', value: CurrencyService().format(cost), monospace: true),
        TechnicalSpecRow(label: 'Technician', value: by),
        TechnicalSpecRow(label: 'Details', value: details),
      ],
      actions: [
        if (log['id'] != null)
          TechnicalInspectorAction(
            label: 'Delete',
            icon: Icons.delete_outline_rounded,
            isDestructive: true,
            onPressed: () {
              Navigator.pop(context);
              _confirmDeleteLog(log['id'] as int, details);
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    final totalCost = _logs.fold(
      0.0,
      (sum, l) => sum + (l['cost'] as num? ?? 0.0),
    );

    return Scaffold(
      appBar: TechnicalAppBar(
        title: widget.deviceName,
        subtitle: '${_logs.length} service logs · #${widget.deviceNumber}',
      ),
      floatingActionButton: SmoothExitFab(
        child: TechnicalFab(
          onPressed: _openAddLogForm,
          tooltip: 'Log service',
          icon: Icons.build_outlined,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TechnicalMetricTile(
              label: 'Total maintenance spend',
              value: CurrencyService().format(totalCost),
              subtitle:
                  '${_logs.length} service interventions for #${widget.deviceNumber}',
              icon: Icons.build_circle_outlined,
            ),
          ),
          Expanded(
            child: _loading
                ? const ShimmerListLoader()
                : _logs.isEmpty
                    ? const EmptyState(
                        icon: Icons.handyman_outlined,
                        title: 'No maintenance logs',
                        subtitle:
                            'Tap + to record a service or repair intervention',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        itemCount: _logs.length,
                        itemBuilder: (ctx, i) {
                          final log = _logs[i];
                          final type = log['service_type'] as String? ?? 'Service';
                          final cost = (log['cost'] as num? ?? 0.0).toDouble();
                          final details = log['details'] as String? ?? '';
                          final by = log['performed_by'] as String? ?? '';
                          final date = log['date'] as String? ?? '';
                          final isPlanned = (log['is_planned'] as int? ?? 0) == 1;

                          return SlideInAndFade(
                            index: i,
                            child: TechnicalTimelineItem(
                              dateLabel: date.length >= 10 ? date.substring(5, 10) : date,
                              title: '$type · ${CurrencyService().format(cost)}',
                              subtitle: [
                                if (details.isNotEmpty) details,
                                if (by.isNotEmpty) by,
                              ].join(' · '),
                              dotColor: isPlanned ? p.caution : p.positive,
                              showConnector: i < _logs.length - 1,
                              onTap: () => _showLogDetail(log),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
