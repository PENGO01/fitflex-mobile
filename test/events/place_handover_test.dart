// Place handover (owner decisions D86–D89, 16 Dec 2026): the purchaser of a
// paid place nobody has claimed changes who runs it; the runner sees the
// ticket QR from the claim link without signing in.
import 'package:fitflexmobile/screens/member/events/event_claim_page.dart';
import 'package:fitflexmobile/screens/member/events/member_event_change_runner_page.dart';
import 'package:fitflexmobile/screens/member/events/member_event_registration_page.dart';
import 'package:fitflexmobile/shared/events/event_claim_link.dart';
import 'package:fitflexmobile/shared/events_flag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/recording_api.dart';
import 'fixtures.dart';
import 's3_support.dart';

const _tok = 'AbCdEfGhIjKlMnOpQrStUvWxYz0123456789abcdefg';

Map<String, dynamic> _handover({int changesLeft = 2}) => {
  'fields': {
    'phone': 'required',
    'email': 'optional',
    'dateOfBirth': 'off',
    'gender': 'off',
    'emergencyContact': 'off',
    'kitSize': 'off',
  },
  'minAge': null,
  'consentText': {
    'version': '2026-11-draft',
    'purchaser_authorised': {
      'en': 'I have their permission to register them.',
      'sw': 'Nina ruhusa yao.',
    },
  },
  'changesLeft': changesLeft,
  'maxChanges': 2,
};

Map<String, dynamic> _paidUnclaimed({bool canChange = true}) =>
    registrationJson(
      firstName: 'Abu',
      lastName: 'Nana',
      status: 'confirmed',
      consentBasis: 'purchaser_authorised',
      isSelf: false,
      claimState: 'unclaimed',
      relation: 'purchased',
      orderStatus: 'confirmed',
      holdExpiresAt: null,
      allowedActions: canChange
          ? const ['cancel_refund', 'change_participant']
          : const ['cancel_refund'],
      handover: canChange ? _handover() : null,
    );

void main() {
  setUp(() {
    debugEventsDiscoveryOverride = true;
    PendingEventClaim.resetMemory();
  });
  tearDown(() => debugEventsDiscoveryOverride = null);

  apiTest('the purchaser sees Change runner only when the server offers it', (
    tester,
    api,
  ) async {
    api.on('GET /me/event-registrations/reg_1', _paidUnclaimed());
    await pumpPage(
      tester,
      api,
      MemberEventRegistrationPage(registrationId: 'reg_1', options: optsS3()),
      user: member,
      size: const Size(375, 1600),
      extraRoutes: s3Routes,
    );
    expect(find.byKey(const Key('reg-change-runner')), findsOneWidget);
    expect(find.text('Change runner'), findsOneWidget);
  });

  apiTest('no handover block, no button', (tester, api) async {
    api.on(
      'GET /me/event-registrations/reg_1',
      _paidUnclaimed(canChange: false),
    );
    await pumpPage(
      tester,
      api,
      MemberEventRegistrationPage(registrationId: 'reg_1', options: optsS3()),
      user: member,
      size: const Size(375, 1600),
      extraRoutes: s3Routes,
    );
    expect(find.byKey(const Key('reg-change-runner')), findsNothing);
  });

  apiTest(
    'change runner: checked locally, confirmed, then the new details are sent with consent',
    (tester, api) async {
      api.on('GET /me/event-registrations/reg_1', _paidUnclaimed());
      api.on('POST /me/event-registrations/reg_1/participant', {
        'registration': _paidUnclaimed(),
        'invitation': {'sent': true, 'channel': 'sms'},
        'ticketRotated': true,
        'changesLeft': 1,
      });
      await pumpPage(
        tester,
        api,
        const MemberEventChangeRunnerPage(registrationId: 'reg_1'),
        user: member,
        size: const Size(375, 1600),
        extraRoutes: s3Routes,
        keepRequests: true,
      );
      expect(find.byKey(const Key('handover-left')), findsOneWidget);

      // Nothing filled: local problems, no request.
      await tapVisible(tester, find.byKey(const Key('handover-submit')));
      expect(
        api.sent('POST', '/me/event-registrations/reg_1/participant'),
        isFalse,
      );
      expect(find.byKey(const Key('handover-consent-needed')), findsOneWidget);

      await typeInto(
        tester,
        find.byKey(const Key('participant-first-0')),
        'Baraka',
      );
      await typeInto(
        tester,
        find.byKey(const Key('participant-last-0')),
        'Kimaro',
      );
      await typeInto(
        tester,
        find.byKey(const Key('participant-phone-0')),
        '0754123456',
      );
      await tapVisible(tester, find.byKey(const Key('participant-consent-0')));
      await tapVisible(tester, find.byKey(const Key('handover-submit')));
      expect(find.text('Change the runner?'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('handover-confirm')));

      final req = api.only('POST', '/me/event-registrations/reg_1/participant');
      final body = req.body as Map;
      expect(body['firstName'], 'Baraka');
      expect(body['lastName'], 'Kimaro');
      expect(body['phone'], '0754123456');
      expect(body['acceptedTerms'], true);
      expect(body['consentTextVersion'], '2026-11-draft');
    },
  );

  apiTest(
    'claim link with handover on: the ticket QR shows without signing in',
    (tester, api) async {
      await PendingEventClaim.save(_tok);
      api.on(
        'GET /event-claims/preview/$_tok',
        claimPreviewJson()..['status'] = 'confirmed',
      );
      api.on('GET /event-claims/ticket/$_tok', {
        'ticket': {
          'id': 'etk_1',
          'displayCode': 'AB12-CD34',
          'state': 'active',
          'issuedAt': '2027-03-02T10:00:00Z',
        },
        'qrPayload':
            'FFEV1:ev1.k1.etk_0123456789abcdef.1.abcdefghijklmnopqrstuv',
        'category': {'id': 'cat_10', 'name': '10K'},
        'participant': {'firstName': 'Abu', 'lastInitial': 'N.'},
      });
      await pumpPage(
        tester,
        api,
        EventClaimPage.link(options: optsS3(handover: true)),
        user: member,
        size: const Size(375, 1600),
        extraRoutes: s3Routes,
        keepRequests: true,
      );
      expect(find.byKey(const Key('claim-link-ticket-qr')), findsOneWidget);
      expect(find.text('Abu N. · 10K'), findsOneWidget);
      expect(find.text('Ticket number AB12-CD34'), findsOneWidget);
      expect(find.byKey(const Key('claim-link-ticket-once')), findsOneWidget);
      // Claiming stays available.
      expect(find.byKey(const Key('claim-confirm')), findsOneWidget);
    },
  );

  apiTest('claim link with handover off: no ticket request, no QR', (
    tester,
    api,
  ) async {
    await PendingEventClaim.save(_tok);
    api.on(
      'GET /event-claims/preview/$_tok',
      claimPreviewJson()..['status'] = 'confirmed',
    );
    await pumpPage(
      tester,
      api,
      EventClaimPage.link(options: optsS3()),
      user: member,
      size: const Size(375, 1600),
      extraRoutes: s3Routes,
      keepRequests: true,
    );
    expect(api.sent('GET', '/event-claims/ticket/$_tok'), isFalse);
    expect(find.byKey(const Key('claim-link-ticket-qr')), findsNothing);
  });
}
