// Custom Gym Passes, fixes from the app UAT (2026-11-29): a pending pass can be
// paid later, "View payment" never opens the FitFlex Pass page for it, and with
// the pass screens off no unreviewed pass string is shown.

import 'package:fitflexmobile/router.dart';
import 'package:fitflexmobile/screens/member/gym_passes/member_gym_passes_page.dart';
import 'package:fitflexmobile/screens/member/widgets/mobile_money_pay.dart';
import 'package:fitflexmobile/screens/member/widgets/pass_state.dart';
import 'package:fitflexmobile/screens/owner/owner_qr_scanner_page.dart';
import 'package:fitflexmobile/shared/gym_passes/gym_pass.dart';
import 'package:fitflexmobile/shared/gym_passes/gym_passes_flag.dart';
import 'package:fitflexmobile/shared/i18n.dart';
import 'package:fitflexmobile/shared/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_api.dart';

FFLocale _sw() => FFLocale()..set(const Locale('sw'));

PaymentRequest _request({String? passPurchaseId}) => PaymentRequest.fromJson({
  'id': 'pay_1',
  'amountTzs': 70000,
  'status': 'pending',
  'productType': 'GYM_SUBSCRIPTION',
  'passPurchaseId': ?passPurchaseId,
});

Map<String, dynamic> _passes({
  String status = 'pending_payment',
  String payment = 'pending',
}) => {
  'purchased': [
    {
      'id': 'gpu_1',
      'status': status,
      'priceTzs': 70000,
      'paymentRequestId': 'pay_1',
      'payment': {'status': payment, 'amountTzs': 70000},
      'gym': {'id': 'g1', 'name': 'Test Gym'},
      'plan': {'name': 'Pair Month', 'category': 'couples'},
      'beneficiaries': const [],
      'slots': {'used': 2, 'limit': 2},
    },
  ],
  'memberships': const [],
};

Future<void> _page(WidgetTester tester, RecordingApi api) => pumpPage(
  tester,
  api,
  const MemberGymPassesPage(),
  user: const {'id': 'm1', 'userType': 'member'},
  size: const Size(400, 1600),
);

final _payButton = find.byKey(const Key('gym-pass-pay-gpu_1'));

void main() {
  tearDown(() => debugGymCustomPassesOverride = null);

  group('View payment', () {
    test('a pending custom pass goes to My gym passes', () {
      debugGymCustomPassesOverride = true;
      expect(
        pendingPaymentRoute(_request(passPurchaseId: 'gpu_1')),
        AppRoutes.memberGymPasses,
      );
    });

    test('with the pass screens off there is nowhere to send it', () {
      debugGymCustomPassesOverride = false;
      expect(pendingPaymentRoute(_request(passPurchaseId: 'gpu_1')), isNull);
    });

    test('every other pending payment goes where it did before', () {
      for (final on in [true, false]) {
        debugGymCustomPassesOverride = on;
        expect(pendingPaymentRoute(_request()), AppRoutes.memberPasses);
        expect(pendingPaymentRoute(null), AppRoutes.memberPasses);
      }
    });
  });

  group('pass label', () {
    String label(FFLocale l, {String? pass, String? name, String? plan}) =>
        directSubscriptionLabel(
          l,
          plan: plan,
          passPurchaseId: pass,
          passName: name,
        );

    test('screens off: the plain, reviewed word for a membership', () {
      debugGymCustomPassesOverride = false;
      expect(label(FFLocale(), pass: 'gpu_1'), 'Membership');
      expect(label(_sw(), pass: 'gpu_1'), 'Uanachama');
      expect(label(_sw(), pass: 'gpu_1'), isNot(contains('SW pending')));
    });

    test('screens on: the pass name, or "Gym pass"', () {
      debugGymCustomPassesOverride = true;
      expect(label(FFLocale(), pass: 'gpu_1'), 'Gym pass');
      expect(
        label(FFLocale(), pass: 'gpu_1', name: 'Pair Month'),
        'Pair Month',
      );
    });

    test('legacy plans read as before either way', () {
      for (final on in [true, false]) {
        debugGymCustomPassesOverride = on;
        expect(
          label(FFLocale(), plan: 'weekly'),
          FFLocale().t('member.plan_weekly'),
        );
        expect(label(FFLocale()), FFLocale().t('member.plan_monthly'));
      }
    });

    test('screens off: the owner scanner shows a scan as it did before', () {
      final result = {
        'pass': <String, dynamic>{'name': 'Pair Month'},
      };
      debugGymCustomPassesOverride = false;
      expect(ownerScanPass(result), isNull);
      debugGymCustomPassesOverride = true;
      expect(ownerScanPass(result), isNotNull);
    });
  });

  group('paying a pending pass later', () {
    apiTest('Pay now opens the mobile money step for that request', (
      tester,
      api,
    ) async {
      debugGymCustomPassesOverride = true;
      api.on('GET /me/gym-passes', _passes());
      api.on('GET /payments/options', {'enabled': true});
      await _page(tester, api);
      expect(_payButton, findsOneWidget);
      await tester.tap(_payButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final panel = tester.widget<MobileMoneyPayPanel>(
        find.byType(MobileMoneyPayPanel),
      );
      expect(panel.paymentRequestId, 'pay_1');
      expect(panel.amountTzs, 70000);
    });

    apiTest('mobile money off: no button', (tester, api) async {
      debugGymCustomPassesOverride = true;
      api.on('GET /me/gym-passes', _passes());
      api.on('GET /payments/options', {'enabled': false});
      await _page(tester, api);
      expect(_payButton, findsNothing);
      expect(find.byKey(const Key('gym-pass-cancel-gpu_1')), findsOneWidget);
    });

    apiTest('an active pass has no button and asks for no payment options', (
      tester,
      api,
    ) async {
      debugGymCustomPassesOverride = true;
      api.on(
        'GET /me/gym-passes',
        _passes(status: 'active', payment: 'approved'),
      );
      await _page(tester, api);
      expect(_payButton, findsNothing);
      expect(api.sent('GET', '/payments/options'), isFalse);
    });
  });
}
