// lib/services/pdf_base_helper.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'company_service.dart';

class PdfBaseHelper {
  static String get companyName {
    final n = CompanyService().name.trim();
    return n.isNotEmpty ? n : 'IT BOX';
  }

  static pw.MemoryImage? getCompanyLogo() {
    if (CompanyService().hasLogo) {
      try {
        final logoFile = File(CompanyService().logoPath);
        if (logoFile.existsSync()) {
          return pw.MemoryImage(logoFile.readAsBytesSync());
        }
      } catch (_) {}
    }
    return null;
  }

  static String sanitizeFilename(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'document' : cleaned;
  }

  static Future<File> writeTempFile(Uint8List bytes, String fileName) async {
    final dir = await getTemporaryDirectory();
    final safe = sanitizeFilename(fileName);
    final file = File('${dir.path}/$safe');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> sharePdfFile(File file, {required String subject}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: subject,
      ),
    );
  }

  static pw.Widget buildBrandedHeader({
    required String title,
    required String subtitle,
    String? rightTitle,
    String? rightSubtitle,
    pw.MemoryImage? logoImage,
    PdfColor accentColor = const PdfColor.fromInt(0xFF171717),
  }) {
    const effectiveInk = PdfColor.fromInt(0xFF171717);
    const mutedInk = PdfColor.fromInt(0xFF737373);
    const borderInk = PdfColor.fromInt(0xFFE4E4E7);
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: borderInk, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            children: [
              if (logoImage != null)
                pw.Container(
                  width: 40,
                  height: 40,
                  margin: const pw.EdgeInsets.only(right: 12),
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    companyName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: effectiveInk,
                    ),
                  ),
                  pw.Text(
                    subtitle,
                    style: const pw.TextStyle(fontSize: 9.5, color: mutedInk),
                  ),
                ],
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                rightTitle ?? title,
                style: pw.TextStyle(
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                  color: effectiveInk,
                ),
              ),
              if (rightSubtitle != null && rightSubtitle.isNotEmpty)
                pw.Text(
                  rightSubtitle,
                  style: const pw.TextStyle(fontSize: 8.5, color: mutedInk),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
