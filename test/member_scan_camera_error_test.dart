import 'package:fitflexmobile/screens/member/member_scan_gym_page.dart';
import 'package:fitflexmobile/shared/i18n.dart';
import 'package:fitflexmobile/shared/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

Widget _app(Widget child, String lang) => FFLocaleScope(
  notifier: FFLocale()..set(Locale(lang)),
  child: MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: SizedBox(width: 320, height: 320, child: child)),
  ),
);

void main() {
  group('member gym scan: camera error view', () {
    for (final lang in ['en', 'sw']) {
      testWidgets('says why in the member language ($lang)', (tester) async {
        var retried = 0;
        await tester.pumpWidget(
          _app(
            MemberScanCameraError(
              code: MobileScannerErrorCode.genericError,
              onRetry: () => retried++,
            ),
            lang,
          ),
        );
        expect(
          find.text(FFLocale.textOf(lang, 'memberScan.camera.error')!),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('member-scan-retry')));
        expect(retried, 1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('no retry when the device cannot scan ($lang)', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            MemberScanCameraError(
              code: MobileScannerErrorCode.unsupported,
              onRetry: () {},
            ),
            lang,
          ),
        );
        expect(
          find.text(FFLocale.textOf(lang, 'memberScan.camera.unsupported')!),
          findsOneWidget,
        );
        expect(find.byKey(const Key('member-scan-retry')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    test('each cause has its own message, in both languages', () {
      expect(
        memberScanCameraErrorKey(MobileScannerErrorCode.permissionDenied),
        'memberScan.camera.denied',
      );
      expect(
        memberScanCameraErrorKey(MobileScannerErrorCode.unsupported),
        'memberScan.camera.unsupported',
      );
      for (final k in [
        'memberScan.camera.denied',
        'memberScan.camera.unsupported',
        'memberScan.camera.error',
      ]) {
        expect(FFLocale.textOf('en', k), isNotNull, reason: k);
        expect(FFLocale.textOf('sw', k), isNotNull, reason: k);
        expect(FFLocale.textOf('sw', k), isNot(FFLocale.textOf('en', k)));
      }
    });
  });
}
