import '../../shared/ff_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app_scope.dart';
import '../../shared/api_error_message.dart';
import '../../shared/components/components.dart';
import '../../shared/design_tokens.dart';
import '../../shared/events/event_ticket.dart';
import '../../shared/i18n.dart';

/// Member-scans-gym check-in (Tech Brief §5): the member scans the static QR
/// posted at the gym entrance. The backend runs the same BL-012 checks as a
/// staff scan, so failures come back with a specific reason.
class MemberScanGymPage extends StatefulWidget {
  const MemberScanGymPage({super.key});

  @override
  State<MemberScanGymPage> createState() => _MemberScanGymPageState();
}

class _MemberScanGymPageState extends State<MemberScanGymPage> {
  final MobileScannerController _camera = MobileScannerController();
  bool _busy = false;
  Map<String, dynamic>? _result;
  String? _error;

  /// An event ticket was scanned here (events S5 §4.7): refused locally.
  bool _eventTicket = false;
  Timer? _eventTicketTimer;

  @override
  void dispose() {
    _eventTicketTimer?.cancel();
    _camera.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || _result != null || _error != null) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;
    if (isEventTicketPayload(code)) {
      if (_eventTicket) return;
      setState(() => _eventTicket = true);
      _eventTicketTimer?.cancel();
      _eventTicketTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _eventTicket = false);
      });
      return;
    }
    setState(() => _busy = true);
    try {
      await _camera.stop();
    } catch (_) {
      // Already stopping while a frame is processed.
    }
    if (!mounted) return;
    final locale = FFLocaleScope.of(context);
    try {
      final res = await AppScope.of(context).api.scanGymQr(code);
      if (mounted) setState(() => _result = res);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(locale, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Tries the camera again after it failed to start.
  Future<void> _retryCamera() async {
    try {
      await _camera.stop();
      await _camera.start();
    } catch (_) {
      // Still unavailable: the error view stays up.
    }
  }

  Future<void> _scanAgain() async {
    setState(() {
      _result = null;
      _error = null;
    });
    await _camera.start();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final gymName = (result?['gym'] as Map?)?['name']?.toString();
    final visit = result?['visitNumberInCycle'];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('member.scanGymQr'))),
      body: ListView(
        padding: const EdgeInsets.all(FFTokens.spacingLg),
        children: [
          if (result == null && _error == null) ...[
            Text(
              context.tr('member.scanGymQrHint'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(FFTokens.radiusMd),
              child: AspectRatio(
                aspectRatio: 1,
                child: MobileScanner(
                  key: const Key('member-gym-scanner'),
                  controller: _camera,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => MemberScanCameraError(
                    code: error.errorCode,
                    onRetry: _retryCamera,
                  ),
                ),
              ),
            ),
            if (_eventTicket) ...[
              const SizedBox(height: 16),
              FFAlert(
                key: const Key('member-gym-event-ticket'),
                message:
                    '${context.tr('memberScan.eventTicket.title')}. '
                    '${context.tr('memberScan.eventTicket.body')}',
                tone: FFAlertTone.warning,
              ),
            ],
            if (_busy) ...[
              const SizedBox(height: 16),
              const Center(child: FFSpinner(size: 32)),
            ],
          ],
          if (result != null)
            FFAlert(
              key: const Key('member-gym-checkin-ok'),
              tone: FFAlertTone.success,
              message: [
                context
                    .tr('member.checkedInAt')
                    .replaceAll('{gym}', gymName ?? ''),
                if (visit != null)
                  context.tr('member.visitNumber').replaceAll('{n}', '$visit'),
              ].join(' · '),
            ),
          if (_error != null)
            FFAlert(
              key: const Key('member-gym-checkin-error'),
              tone: FFAlertTone.error,
              message: _error!,
            ),
          if (result != null || _error != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FFButton(
                    label: context.tr('member.scanAgain'),
                    onPressed: _scanAgain,
                    variant: FFButtonVariant.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FFButton(
                    label: context.tr('member.done'),
                    onPressed: () => Navigator.pop(context, result != null),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// i18n key for why the camera could not start.
String memberScanCameraErrorKey(MobileScannerErrorCode code) => switch (code) {
  MobileScannerErrorCode.permissionDenied => 'memberScan.camera.denied',
  MobileScannerErrorCode.unsupported => 'memberScan.camera.unsupported',
  _ => 'memberScan.camera.error',
};

/// Shown in place of the camera when it cannot start: why, in the member's
/// language, with a way to try again (not offered when the device has no
/// camera to try).
class MemberScanCameraError extends StatelessWidget {
  const MemberScanCameraError({
    super.key,
    required this.code,
    required this.onRetry,
  });

  final MobileScannerErrorCode code;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      key: const Key('member-scan-camera-error'),
      color: theme.colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(FFTokens.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                FFIcons.cameraOff,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: FFTokens.spacingSm),
              Text(
                context.tr(memberScanCameraErrorKey(code)),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              if (code != MobileScannerErrorCode.unsupported) ...[
                const SizedBox(height: FFTokens.spacingMd),
                FFButton(
                  key: const Key('member-scan-retry'),
                  label: context.tr('common.retry'),
                  icon: FFIcons.refreshCw,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
