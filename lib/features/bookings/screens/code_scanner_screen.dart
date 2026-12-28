import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../data/attendance_store.dart' show codeOf;

/// Reads one QR code with the camera and returns its text. The picture stays
/// on the device. Closes by itself on the first code that looks like ours.
class CodeScannerScreen extends StatefulWidget {
  const CodeScannerScreen({super.key});

  @override
  State<CodeScannerScreen> createState() => _CodeScannerScreenState();
}

class _CodeScannerScreenState extends State<CodeScannerScreen> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false, _foreign = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _found(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final text = b.rawValue ?? '';
      if (text.startsWith('jordanside:trip:') && codeOf(text) != null) {
        _done = true;
        Navigator.pop(context, text);
        return;
      }
      if (text.isNotEmpty && !_foreign) setState(() => _foreign = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Scan the code', 'اعمل scan للكود')),
        body: Column(children: [
          Expanded(
            child: MobileScanner(
              controller: _camera,
              onDetect: _found,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: JsNotice(
                    tone: JsTone.warning,
                    icon: Icons.no_photography_outlined,
                    title: context.tr('The camera did not open', 'الكاميرا ما فتحت'),
                    text: context.tr('Allow the camera for JordanSide, or go back and type the letters.', 'اسمح للكاميرا لـ JordanSide، أو ارجع واكتب الأحرف.'),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: JsLabel(
                _foreign
                    ? context.tr('This is not a JordanSide trip code.', 'هاد مش كود رحلة من JordanSide.')
                    : context.tr('Point the camera at the code on the traveller’s phone.', 'وجّه الكاميرا على الكود اللي بتلفون المسافر.'),
                align: TextAlign.center,
              ),
            ),
          ),
        ]),
      );
}
