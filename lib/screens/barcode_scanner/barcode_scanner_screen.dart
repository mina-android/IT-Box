// lib/screens/barcode_scanner/barcode_scanner_screen.dart
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../database/database_helper.dart';
import '../../models/access_point.dart';
import '../../models/custody_document.dart';
import '../../models/electronic.dart';
import '../../models/laptop.dart';
import '../../models/mifi.dart';
import '../../models/network_device.dart';
import '../../models/other_device.dart';
import '../../models/printer.dart';
import '../../models/wifi_network.dart';
import '../../services/custody_pdf_service.dart';
import '../../services/qr_payload_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../access_points/access_point_form_screen.dart';
import '../custody_documents/custody_documents_screen.dart';
import '../documents_vault/document_viewer_screen.dart';
import '../electronics/electronic_form_screen.dart';
import '../laptops/laptop_form_screen.dart';
import '../mifis/mifi_form_screen.dart';
import '../network_devices/network_device_form_screen.dart';
import '../others/other_device_form_screen.dart';
import '../printers/printer_form_screen.dart';
import '../wifi_networks/wifi_network_form_screen.dart';

class BarcodeScannerScreen extends StatefulWidget {
  final bool returnCodeOnly;
  const BarcodeScannerScreen({super.key, this.returnCodeOnly = false});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _resetScanner() {
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) {
      return;
    }
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) {
      return;
    }

    final rawVal = barcodes.first.rawValue;
    if (rawVal == null || rawVal.trim().isEmpty) {
      return;
    }

    final code = rawVal.trim();

    if (widget.returnCodeOnly) {
      Navigator.pop(context, code);
      return;
    }

    setState(() => _isProcessing = true);

    final payload = QrPayloadService.parse(code);
    switch (payload) {
      case CustodyQrPayload():
        await _handleCustodyScan(payload);
        break;
      case WifiQrPayload():
        await _handleWifiScan(payload);
        break;
      case AssetQrPayload():
        await _handleAssetScan(payload.code);
        break;
    }
  }

  // ── Custody Document Verification (#9) ──────────────────────────────────────
  Future<void> _handleCustodyScan(CustodyQrPayload payload) async {
    final db = DatabaseHelper();
    final docs = await db.getCustodyDocuments();
    final match = docs
        .where(
          (d) => d.documentNumber.trim().toLowerCase() == payload.documentNumber.trim().toLowerCase(),
        )
        .firstOrNull;

    if (!mounted) {
      return;
    }
    _showCustodySheet(payload.documentNumber, match);
  }

  void _showCustodySheet(String docNumber, CustodyDocument? doc) {
    showTechnicalBottomSheet(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                doc != null ? Icons.verified_rounded : Icons.warning_amber_rounded,
                color: doc != null
                    ? TechnicalPalette.of(context).positive
                    : TechnicalPalette.of(context).caution,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc != null ? 'Verified Custody Slip' : 'Custody Record Not Found',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      docNumber,
                      style: credentialFont(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          if (doc != null) ...[
            TechnicalSpecRow(label: 'Title', value: doc.title),
            TechnicalSpecRow(label: 'Employee', value: doc.employeeName),
            TechnicalSpecRow(label: 'Handover Date', value: doc.handoverDate, monospace: true),
            if (doc.dueDate.isNotEmpty) TechnicalSpecRow(label: 'Return Due', value: doc.dueDate, monospace: true),
            TechnicalSpecRow(
              label: 'Signature',
              value: doc.signatureBase64.trim().isNotEmpty ? 'Signed' : 'Unsigned',
            ),
            TechnicalSpecRow(
              label: 'Items (${doc.items.length})',
              value: doc.items.isEmpty
                  ? '—'
                  : doc.items
                      .map((it) => it.deviceNumber.isNotEmpty
                          ? '${it.deviceName} (${it.deviceNumber})'
                          : it.deviceName)
                      .join(', '),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        nav.pop();
                        try {
                          final file = await CustodyPdfService.ensureCustodyPdfFile(doc);
                          if (!mounted) {
                            return;
                          }
                          await nav.push(
                            MaterialPageRoute(
                              builder: (_) => DocumentViewerScreen(
                                title: doc.documentNumber,
                                filePath: file.path,
                                isPdf: true,
                                emailRecipient: doc.employeeEmail,
                                emailEmployeeName: doc.employeeName,
                                emailDeviceLabel: doc.title,
                              ),
                            ),
                          );
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Failed to open PDF: $e')),
                          );
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text('View PDF'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        nav.pop();
                        await nav.push(
                          MaterialPageRoute(
                            builder: (_) => CustodyDocumentsScreen(initialItemId: doc.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open Record'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ] else ...[
            Text(
              'No custody slip with document number "$docNumber" exists in the active organization database.',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 20),
          ],
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Scan Next Item'),
            ),
          ),
        ],
      ),
    ).whenComplete(_resetScanner);
  }

  // ── Wi-Fi QR Code Importer (#6) ─────────────────────────────────────────────
  Future<void> _handleWifiScan(WifiQrPayload payload) async {
    final db = DatabaseHelper();
    final results = await Future.wait([
      db.getWifiNetworks(),
      db.getNetworkDevices(),
      db.getMiFis(),
    ]);

    final wifiNets = results[0] as List<WifiNetwork>;
    final routers = results[1] as List<NetworkDevice>;
    final mifis = results[2] as List<MiFi>;

    final needle = payload.ssid.trim().toLowerCase();
    _WifiDuplicateMatch? duplicate;

    for (final w in wifiNets) {
      if (w.networkName.trim().toLowerCase() == needle) {
        duplicate = _WifiDuplicateMatch(
          source: 'Wi-Fi Vault',
          onOpenEdit: (ctx) => Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => WifiNetworkFormScreen(network: w)),
          ),
        );
        break;
      }
    }
    if (duplicate == null) {
      for (final r in routers) {
        if (r.wifiName.trim().toLowerCase() == needle) {
          duplicate = _WifiDuplicateMatch(
            source: 'Router (${r.deviceNumber})',
            onOpenEdit: (ctx) => Navigator.push(
              ctx,
              MaterialPageRoute(builder: (_) => NetworkDeviceFormScreen(device: r)),
            ),
          );
          break;
        }
      }
    }
    if (duplicate == null) {
      for (final m in mifis) {
        if (m.wifiName.trim().toLowerCase() == needle) {
          duplicate = _WifiDuplicateMatch(
            source: 'MiFi (${m.deviceNumber})',
            onOpenEdit: (ctx) => Navigator.push(
              ctx,
              MaterialPageRoute(builder: (_) => MiFiFormScreen(mifi: m)),
            ),
          );
          break;
        }
      }
    }

    if (!mounted) {
      return;
    }

    showTechnicalBottomSheet(
      context: context,
      child: _WifiQrPreviewSheet(
        payload: payload,
        duplicate: duplicate,
      ),
    ).whenComplete(_resetScanner);
  }

  // ── Asset Lookup Hub (#1) ───────────────────────────────────────────────────
  Future<void> _handleAssetScan(String code) async {
    final db = DatabaseHelper();
    final results = await Future.wait([
      db.getLaptops(),
      db.getNetworkDevices(),
      db.getPrinters(),
      db.getElectronics(),
      db.getMiFis(),
      db.getAccessPoints(),
      db.getOtherDevices(),
    ]);

    final laptops = results[0] as List<Laptop>;
    final networkDevs = results[1] as List<NetworkDevice>;
    final printers = results[2] as List<Printer>;
    final electronics = results[3] as List<Electronic>;
    final mifis = results[4] as List<MiFi>;
    final accessPoints = results[5] as List<AccessPoint>;
    final otherDevices = results[6] as List<OtherDevice>;

    final needle = code.toLowerCase();
    _MatchedAsset? match;

    for (final l in laptops) {
      if (l.laptopNumber.toLowerCase() == needle) {
        match = _MatchedAsset(
          category: 'Laptop',
          number: l.laptopNumber,
          name: l.model,
          userOrLocation: l.user,
          status: l.condition,
          buildEditScreen: () => LaptopFormScreen(laptop: l),
        );
        break;
      }
    }
    if (match == null) {
      for (final n in networkDevs) {
        if (n.deviceNumber.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: 'Router',
            number: n.deviceNumber,
            name: n.model,
            userOrLocation: n.deviceLocation,
            status: n.serviceProvider,
            buildEditScreen: () => NetworkDeviceFormScreen(device: n),
          );
          break;
        }
      }
    }
    if (match == null) {
      for (final p in printers) {
        if (p.printerNumber.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: 'Printer',
            number: p.printerNumber,
            name: p.model,
            userOrLocation: p.location,
            status: p.condition,
            buildEditScreen: () => PrinterFormScreen(printer: p),
          );
          break;
        }
      }
    }
    if (match == null) {
      for (final e in electronics) {
        if (e.deviceNumber.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: 'Electronic',
            number: e.deviceNumber,
            name: e.deviceName,
            userOrLocation: e.details,
            status: e.status,
            buildEditScreen: () => ElectronicFormScreen(electronic: e),
          );
          break;
        }
      }
    }
    if (match == null) {
      for (final m in mifis) {
        if (m.deviceNumber.toLowerCase() == needle || m.tag.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: 'MiFi',
            number: m.deviceNumber,
            name: m.model,
            userOrLocation: m.phoneNumber,
            status: m.status,
            buildEditScreen: () => MiFiFormScreen(mifi: m),
          );
          break;
        }
      }
    }
    if (match == null) {
      for (final ap in accessPoints) {
        if (ap.deviceNumber.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: 'Access Point',
            number: ap.deviceNumber,
            name: ap.model,
            userOrLocation: ap.location,
            status: ap.portNumber,
            buildEditScreen: () => AccessPointFormScreen(ap: ap),
          );
          break;
        }
      }
    }
    if (match == null) {
      for (final o in otherDevices) {
        if (o.deviceName.toLowerCase() == needle || o.model.toLowerCase() == needle) {
          match = _MatchedAsset(
            category: o.deviceType,
            number: o.model,
            name: o.deviceName,
            userOrLocation: o.notes,
            status: 'Registered',
            buildEditScreen: () => OtherDeviceFormScreen(device: o),
          );
          break;
        }
      }
    }

    if (!mounted) {
      return;
    }

    if (match != null) {
      _showKnownAssetSheet(match);
    } else {
      _showUnknownAssetSheet(code);
    }
  }

  void _showKnownAssetSheet(_MatchedAsset asset) {
    showTechnicalBottomSheet(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.available, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(asset.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Tag / S/N: ${asset.number}', style: credentialFont(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          TechnicalSpecRow(label: 'Category', value: asset.category),
          TechnicalSpecRow(label: 'Assigned / Location', value: asset.userOrLocation.isNotEmpty ? asset.userOrLocation : '—'),
          TechnicalSpecRow(label: 'Status / Info', value: asset.status.isNotEmpty ? asset.status : '—'),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                final nav = Navigator.of(context);
                nav.pop();
                await nav.push(
                  MaterialPageRoute(builder: (_) => asset.buildEditScreen()),
                );
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit Asset'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Scan Next Item'),
            ),
          ),
        ],
      ),
    ).whenComplete(_resetScanner);
  }

  void _showUnknownAssetSheet(String code) {
    showTechnicalBottomSheet(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: TechnicalPalette.of(context).caution, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Asset not registered in IT Box',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      'Code: $code',
                      style: credentialFont(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _showRegisterCategoryPicker(code);
              },
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text('Register New Asset'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      showSnack(context, 'Code copied to clipboard');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Code'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Scan Next'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).whenComplete(_resetScanner);
  }

  void _showRegisterCategoryPicker(String code) {
    final categories = <({String label, IconData icon, Widget Function() build})>[
      (label: 'Laptop', icon: Icons.laptop_mac_rounded, build: () => LaptopFormScreen(initialCode: code)),
      (label: 'Router / Network Device', icon: Icons.router_rounded, build: () => NetworkDeviceFormScreen(initialCode: code)),
      (label: 'MiFi', icon: Icons.wifi_tethering_rounded, build: () => MiFiFormScreen(initialCode: code)),
      (label: 'Access Point', icon: Icons.cell_tower_rounded, build: () => AccessPointFormScreen(initialCode: code)),
      (label: 'Printer', icon: Icons.print_rounded, build: () => PrinterFormScreen(initialCode: code)),
      (label: 'Electronic', icon: Icons.devices_other_rounded, build: () => ElectronicFormScreen(initialCode: code)),
      (label: 'Other Device', icon: Icons.category_outlined, build: () => OtherDeviceFormScreen(initialCode: code)),
    ];

    showTechnicalBottomSheet(
      context: context,
      title: 'Register New Asset',
      subtitle: 'Pre-fills tag: $code',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final cat in categories) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.cardSurface(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkBorder
                      : AppColors.lightBorder,
                ),
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: Icon(cat.icon, color: Theme.of(context).colorScheme.primary),
                title: Text(cat.label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () async {
                  final nav = Navigator.of(context);
                  nav.pop();
                  await nav.push(MaterialPageRoute(builder: (_) => cat.build()));
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TechnicalAppBar(
        title: 'Asset Barcode / QR Scanner',
        actions: [
          TechnicalIconButton(
            icon: Icons.flash_on_rounded,
            tooltip: 'Toggle Flash',
            onPressed: () => _controller.toggleTorch(),
          ),
          TechnicalIconButton(
            icon: Icons.cameraswitch_rounded,
            tooltip: 'Switch Camera',
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _handleBarcode,
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Align Asset, Wi-Fi, or Custody QR inside the frame',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchedAsset {
  final String category;
  final String number;
  final String name;
  final String userOrLocation;
  final String status;
  final Widget Function() buildEditScreen;

  const _MatchedAsset({
    required this.category,
    required this.number,
    required this.name,
    required this.userOrLocation,
    required this.status,
    required this.buildEditScreen,
  });
}

class _WifiDuplicateMatch {
  final String source;
  final Future<void> Function(BuildContext context) onOpenEdit;

  const _WifiDuplicateMatch({
    required this.source,
    required this.onOpenEdit,
  });
}

class _WifiQrPreviewSheet extends StatefulWidget {
  final WifiQrPayload payload;
  final _WifiDuplicateMatch? duplicate;

  const _WifiQrPreviewSheet({
    required this.payload,
    this.duplicate,
  });

  @override
  State<_WifiQrPreviewSheet> createState() => _WifiQrPreviewSheetState();
}

class _WifiQrPreviewSheetState extends State<_WifiQrPreviewSheet> {
  bool _obscured = true;
  Timer? _autoObscureTimer;

  @override
  void dispose() {
    _autoObscureTimer?.cancel();
    super.dispose();
  }

  void _toggleReveal() {
    _autoObscureTimer?.cancel();
    if (_obscured) {
      setState(() => _obscured = false);
      _autoObscureTimer = Timer(const Duration(seconds: 30), () {
        if (mounted) {
          setState(() => _obscured = true);
        }
      });
    } else {
      setState(() => _obscured = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasPassword = widget.payload.password.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.wifi_rounded, color: TechnicalPalette.of(context).textPrimary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Wi-Fi QR Code Detected',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    widget.payload.ssid,
                    style: credentialFont(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.75)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.payload.security.toUpperCase(),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        ),
        if (widget.duplicate != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: TechnicalPalette.of(context).caution.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TechnicalPalette.of(context).caution.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: TechnicalPalette.of(context).caution, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Already registered in ${widget.duplicate!.source}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final parentCtx = nav.context;
                    nav.pop();
                    await widget.duplicate!.onOpenEdit(parentCtx);
                  },
                  child: const Text('View / Edit'),
                ),
              ],
            ),
          ),
        ],
        const Divider(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cardSurface(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkBorder
                  : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.key_rounded, size: 18, color: Colors.grey),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Password',
                      style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !hasPassword
                          ? '(Open Network)'
                          : (_obscured ? '•' * widget.payload.password.length.clamp(8, 16) : widget.payload.password),
                      style: credentialFont(fontSize: 13.5),
                    ),
                  ],
                ),
              ),
              if (hasPassword)
                IconButton(
                  icon: Icon(_obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                  tooltip: _obscured ? 'Reveal (auto-hides in 30s)' : 'Hide Password',
                  onPressed: _toggleReveal,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () async {
              final nav = Navigator.of(context);
              nav.pop();
              await nav.push(
                MaterialPageRoute(
                  builder: (_) => WifiNetworkFormScreen(
                    initialSsid: widget.payload.ssid,
                    initialPassword: widget.payload.password,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Save to Wi-Fi Vault'),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (hasPassword) ...[
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.payload.password));
                      showSnack(context, 'Wi-Fi password copied');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Password'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: SizedBox(
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Scan Next'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
