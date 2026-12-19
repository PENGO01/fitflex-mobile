import '../../../../shared/ff_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/i18n.dart';
import '../data/communication_models.dart';
import '../../../../shared/formatters.dart';

/// "5 Oct, 09:30", formatted like dates elsewhere in the owner app.
/// Swahili reads "5 Okt 2026, 9:30 asubuhi" (shared formatter).
String formatWhen(BuildContext context, DateTime at) =>
    context.localDateTimeText(at);

/// "5 Oct" — a day, for date-range filters.
String formatDay(DateTime at) => DateFormat('d MMM').format(at);

/// Localised name for a reason a member was skipped on a channel.
String skipReasonLabel(BuildContext context, String reason) {
  const known = {
    'in_app_marketing_off',
    'push_marketing_off',
    'whatsapp_marketing_not_opted_in',
    'whatsapp_opted_out',
    'whatsapp_transactional_off',
    'no_device',
    'no_phone',
    'push_disabled',
    'whatsapp_not_configured',
    'whatsapp_disabled',
    'whatsapp_template_not_approved',
    'sms_marketing_not_opted_in',
    'sms_opted_out',
    'sms_transactional_off',
    'sms_not_configured',
    'invalid_phone',
    'marketing_cap',
    'account_suspended',
    'member_not_found',
    'not_gym_member',
  };
  return known.contains(reason) ? context.tr('comms.skip.$reason') : reason;
}

String channelLabel(BuildContext context, CommChannel c) =>
    context.tr('comms.channel.${c.wire}');

IconData channelIcon(CommChannel c) => switch (c) {
  CommChannel.inApp => FFIcons.inbox,
  CommChannel.push => FFIcons.bellRing,
  CommChannel.whatsapp => FFIcons.messageSquareText,
  CommChannel.sms => FFIcons.messageSquareMore,
};
