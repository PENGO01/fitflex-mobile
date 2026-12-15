// Links sent by SMS come back with "§" where the token had "_" (live test,
// 15 Dec 2026). repairSmsLinkToken puts the "_" back.
import 'package:fitflexmobile/shared/i18n.dart';
import 'package:fitflexmobile/shared/sms_link_token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '"§" raw or percent-encoded becomes "_"; other tokens are untouched',
    () {
      expect(repairSmsLinkToken('ab§cd'), 'ab_cd');
      expect(repairSmsLinkToken('ab%C2%A7cd%c2%a7ef'), 'ab_cd_ef');
      expect(repairSmsLinkToken('abcDEF123-_'), 'abcDEF123-_');
    },
  );

  test(
    'the invalid-link help has English and a marked Swahili placeholder',
    () {
      for (final k in ['events.claim.invalidAsk', 'friendInvite.invalidBody']) {
        expect(FFLocale.textOf('en', k), isNot(k), reason: k);
        expect(
          FFLocale.textOf('sw', k),
          '[SW-PENDING] ${FFLocale.textOf('en', k)}',
          reason: k,
        );
      }
    },
  );
}
