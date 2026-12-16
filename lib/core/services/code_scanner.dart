import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_colors.dart';

// камера, що розпізнає qr-коди і штрихкоди. у тестах і там, де камери немає, — підміна
abstract interface class CodeScanner {
  Widget build(BuildContext context, {required ValueChanged<String> onCode});
}

class CameraCodeScanner implements CodeScanner {
  const CameraCodeScanner();

  @override
  Widget build(BuildContext context, {required ValueChanged<String> onCode}) => _CameraView(onCode: onCode);
}

// без камери: лишається тільки ручне введення
class NoCameraScanner implements CodeScanner {
  const NoCameraScanner();

  @override
  Widget build(BuildContext context, {required ValueChanged<String> onCode}) => const _Unavailable();
}

class _CameraView extends StatefulWidget {
  const _CameraView({required this.onCode});

  final ValueChanged<String> onCode;

  @override
  State<_CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<_CameraView> {
  // qr на пропуску та code128 / ean на інвентарних бірках
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode, BarcodeFormat.code128, BarcodeFormat.code39, BarcodeFormat.ean13],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  var _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    // системний запит дозволу на камеру з’являється під час першого відкриття
    errorBuilder: (_, error) => _Unavailable(
      message: error.errorCode == MobileScannerErrorCode.permissionDenied
          ? 'Немає доступу до камери. Дозвольте його в Параметрах → Полиця або введіть код вручну.'
          : null,
    ),
    onDetect: (capture) {
      final value = capture.barcodes.map((b) => b.rawValue).nonNulls.firstOrNull;
      if (value == null || _done) return;
      _done = true;
      widget.onCode(value);
    },
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.ink,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          message ?? 'Камера недоступна. Введіть код вручну.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.onInkMuted, fontSize: 16),
        ),
      ),
    ),
  );
}
