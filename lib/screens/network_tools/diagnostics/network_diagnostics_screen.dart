// lib/screens/network_tools/diagnostics/network_diagnostics_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../../services/network_diagnostics_service.dart';
import '../../../widgets/common_widgets.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/haptics.dart';

enum DiagnosticTab {
  dns,
  portCheck,
  speed,
}

class NetworkDiagnosticsScreen extends StatefulWidget {
  const NetworkDiagnosticsScreen({super.key});

  @override
  State<NetworkDiagnosticsScreen> createState() => _NetworkDiagnosticsScreenState();
}

class _NetworkDiagnosticsScreenState extends State<NetworkDiagnosticsScreen> {
  final _service = NetworkDiagnosticsService();

  DiagnosticTab _activeTab = DiagnosticTab.dns;

  // DNS inputs & state
  final _dnsHostCtrl = TextEditingController(text: 'google.com');
  DnsLookupResult? _dnsResult;
  bool _dnsLoading = false;

  // Port Check inputs & state
  final _portHostCtrl = TextEditingController(text: '192.168.1.1');
  final _portCtrl = TextEditingController(text: '80');
  PortCheckResult? _portResult;
  bool _portLoading = false;

  // Speed Estimate inputs & state
  final _speedUrlCtrl = TextEditingController(text: 'http://192.168.1.1/');
  SpeedEstimateResult? _speedResult;
  bool _speedLoading = false;

  @override
  void dispose() {
    _dnsHostCtrl.dispose();
    _portHostCtrl.dispose();
    _portCtrl.dispose();
    _speedUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _runDns() async {
    final host = _dnsHostCtrl.text.trim();
    if (host.isEmpty) return;
    setState(() => _dnsLoading = true);
    AppHaptics.tap(context, HapticStrength.light);

    final res = await _service.resolveDns(host);
    if (!mounted) return;
    setState(() {
      _dnsResult = res;
      _dnsLoading = false;
    });
  }

  Future<void> _runPortCheck() async {
    final host = _portHostCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 80;
    if (host.isEmpty) return;
    setState(() => _portLoading = true);
    AppHaptics.tap(context, HapticStrength.light);

    final res = await _service.checkPort(host, port);
    if (!mounted) return;
    setState(() {
      _portResult = res;
      _portLoading = false;
    });
  }

  Future<void> _runSpeed() async {
    final url = _speedUrlCtrl.text.trim();
    if (url.isEmpty) return;
    setState(() => _speedLoading = true);
    AppHaptics.tap(context, HapticStrength.light);

    final res = await _service.estimateSpeed(url);
    if (!mounted) return;
    setState(() {
      _speedResult = res;
      _speedLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: const TechnicalAppBar(
        title: 'Network Diagnostics Suite',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (_activeTab == DiagnosticTab.dns) ...[
            const _InstructionCard(
              icon: Icons.dns_rounded,
              title: 'How to use DNS Lookup',
              steps: [
                'Enter a domain name (e.g. google.com) or local hostname (e.g. printer.local).',
                'Tap Resolve to query the device DNS resolver for IPv4/IPv6 addresses.',
                'Check the response latency (ms) to verify DNS resolution health.',
              ],
            ),
            const SizedBox(height: 12),
            TechnicalSectionCard(
              title: 'Hostname / FQDN',
              icon: Icons.dns_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _dnsHostCtrl,
                        decoration: const InputDecoration(
                          hintText: 'e.g. gateway.local, google.com',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _dnsLoading ? null : _runDns,
                      icon: _dnsLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: TechnicalPalette.of(context).primaryOnFill,
                              ),
                            )
                          : const Icon(Icons.search_rounded),
                      label: const Text('Resolve'),
                    ),
                  ],
                ),
              ],
            ),
            if (_dnsResult != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Query Results for "${_dnsResult!.hostname}"', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('${_dnsResult!.elapsedMs} ms', style: TextStyle(color: cs.primary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const Divider(height: 24),
                    if (_dnsResult!.error != null)
                      Text('Error: ${_dnsResult!.error}', style: TextStyle(color: cs.error))
                    else if (_dnsResult!.addresses.isEmpty)
                      const Text('No DNS records returned.')
                    else
                      ..._dnsResult!.addresses.map((a) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle_outline_rounded, size: 16, color: TechnicalPalette.of(context).positive),
                                const SizedBox(width: 8),
                                Text(a, style: credentialFont(fontWeight: FontWeight.w500)),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
            ],
          ] else if (_activeTab == DiagnosticTab.portCheck) ...[
            const _InstructionCard(
              icon: Icons.lan_rounded,
              title: 'How to use Port Probe',
              steps: [
                'Enter the target IP address or hostname and a TCP port number.',
                'Tap a quick port chip below to test common enterprise services.',
                'OPEN means a service is listening; CLOSED / FILTERED means blocked or unreachable.',
              ],
            ),
            const SizedBox(height: 12),
            TechnicalSectionCard(
              title: 'Target Host & Port',
              icon: Icons.lan_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: AppTextField(
                        controller: _portHostCtrl,
                        decoration: const InputDecoration(labelText: 'Host / IP'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppTextField(
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Port'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in const [
                      ('22', '22 SSH'),
                      ('53', '53 DNS'),
                      ('80', '80 HTTP'),
                      ('443', '443 HTTPS'),
                      ('445', '445 SMB'),
                      ('3389', '3389 RDP'),
                      ('8080', '8080 Alt'),
                      ('9100', '9100 Print'),
                    ])
                      TechnicalFilterPill(
                        label: p.$2,
                        selected: _portCtrl.text.trim() == p.$1,
                        onTap: () => setState(() => _portCtrl.text = p.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _portLoading ? null : _runPortCheck,
                    icon: _portLoading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: TechnicalPalette.of(context).primaryOnFill,
                            ),
                          )
                        : const Icon(Icons.bolt_rounded),
                    label: const Text('Probe Port'),
                  ),
                ),
              ],
            ),
            if (_portResult != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_portResult!.host}:${_portResult!.port}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (_portResult!.isOpen
                                    ? TechnicalPalette.of(context).positive
                                    : TechnicalPalette.of(context).negative)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _portResult!.isOpen ? 'OPEN' : 'CLOSED / FILTERED',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _portResult!.isOpen
                                  ? TechnicalPalette.of(context).positive
                                  : TechnicalPalette.of(context).negative,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Response Latency: ${_portResult!.latencyMs} ms', style: const TextStyle(fontSize: 12)),
                    if (_portResult!.banner != null) ...[
                      const SizedBox(height: 8),
                      Text('Service Banner: ${_portResult!.banner}', style: credentialFont(fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ],
          ] else ...[
            const _InstructionCard(
              icon: Icons.speed_rounded,
              title: 'How to use Throughput Estimator',
              steps: [
                'Enter an HTTP or HTTPS URL on your LAN (e.g. router gateway http://192.168.1.1/) or a test endpoint.',
                'Tap Test Link Speed to measure transfer latency (ms) and estimated download throughput (Mbps).',
                'For accurate Wi-Fi/LAN testing, point to a local file or router web interface.',
              ],
            ),
            const SizedBox(height: 12),
            TechnicalSectionCard(
              title: 'HTTP Throughput Endpoint',
              icon: Icons.speed_outlined,
              children: [
                AppTextField(
                  controller: _speedUrlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'e.g. http://192.168.1.1/ or test asset',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _speedLoading ? null : _runSpeed,
                    icon: _speedLoading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: TechnicalPalette.of(context).primaryOnFill,
                            ),
                          )
                        : const Icon(Icons.speed_rounded),
                    label: const Text('Test Link Speed'),
                  ),
                ),
              ],
            ),
            if (_speedResult != null) ...[
              const SizedBox(height: 16),
              TechnicalSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ESTIMATED LINK SPEED', style: TextStyle(fontSize: 11, color: cs.primary, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      '${_speedResult!.downloadMbps.toStringAsFixed(2)} Mbps',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text('Transfer Latency: ${_speedResult!.latencyMs} ms', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.7))),
                    if (_speedResult!.error != null) ...[
                      const SizedBox(height: 6),
                      Text('Note: ${_speedResult!.error}', style: TextStyle(fontSize: 11, color: TechnicalPalette.of(context).caution)),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: TechnicalBottomSlotBar(
            labels: const ['DNS Lookup', 'Port Probe', 'Throughput'],
            selectedIndex: _activeTab.index,
            onChanged: (i) => setState(() => _activeTab = DiagnosticTab.values[i]),
          ),
        ),
      ),
    );
  }
}

class _InstructionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> steps;

  const _InstructionCard({
    required this.icon,
    required this.title,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${i + 1}. ${steps[i]}',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: cs.onSurface.withValues(alpha: 0.78),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
