// lib/screens/settings/custody_template_form_screen.dart
import 'package:material_ui/material_ui.dart';
import '../../models/custody_document.dart';
import '../../services/custody_pdf_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class CustodyTemplateFormScreen extends StatefulWidget {
  const CustodyTemplateFormScreen({super.key});

  @override
  State<CustodyTemplateFormScreen> createState() =>
      _CustodyTemplateFormScreenState();
}

class _CustodyTemplateFormScreenState extends State<CustodyTemplateFormScreen> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: CustodyPdfService.effectiveDefaultAgreementText,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await CustodyPdfService.saveDefaultAgreementText(_ctrl.text);
    if (!mounted) {
      return;
    }
    showSnack(context, 'Default custody agreement updated');
    Navigator.pop(context, true);
  }

  void _resetToDefault() {
    setState(() {
      _ctrl.text = CustodyDocument.defaultAgreementText;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);
    return Scaffold(
      appBar: const TechnicalAppBar(
        title: 'Custody slip template',
        subtitle: 'Default legal & handover text',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            'This text is used automatically when generating new single or bulk Custody Slip PDFs.',
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _ctrl,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Default agreement text',
              alignLabelWithHint: true,
              hintText: 'Enter custody handover terms...',
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _resetToDefault,
              icon: const Icon(Icons.restart_alt_rounded, size: 17),
              label: const Text('Reset to built-in default'),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save template'),
            ),
          ),
        ],
      ),
    );
  }
}
