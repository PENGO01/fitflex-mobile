import '../../../shared/ff_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app_scope.dart';
import '../../../router.dart';
import '../../../shared/api_client.dart';
import '../../../shared/api_error_message.dart';
import '../../../shared/components/components.dart';
import '../../../shared/design_tokens.dart';
import '../../../shared/events/event_detail.dart';
import '../../../shared/events/event_order.dart';
import '../../../shared/events/events_checkout.dart';
import '../../../shared/i18n.dart';
import 'register/participant_form.dart';

/// Place handover (owner decisions D86–D89, 16 Dec 2026): the purchaser of
/// a paid place nobody has claimed gives it to someone else. The form is
/// the checkout participant card for this place's category; the server
/// checks it the same way, stops the old link and ticket code, and texts
/// the new link to the new runner.
class MemberEventChangeRunnerPage extends StatefulWidget {
  const MemberEventChangeRunnerPage({super.key, required this.registrationId});

  final String registrationId;

  @override
  State<MemberEventChangeRunnerPage> createState() =>
      _MemberEventChangeRunnerPageState();
}

class _MemberEventChangeRunnerPageState
    extends State<MemberEventChangeRunnerPage> {
  EventRegistration? _reg;
  EventParticipantInput? _input;
  Map<String, FieldProblem> _problems = const {};
  bool _loading = true;
  bool _busy = false;
  Object? _error;

  ApiClient get _api => AppScope.of(context).api;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await _api.getEventRegistration(widget.registrationId);
      if (!mounted) return;
      final reg = EventRegistration.fromJson(json);
      setState(() {
        _reg = reg;
        _input = EventParticipantInput(
          ticketTypeId: reg.ticketTypeId,
          categoryId: reg.categoryId,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final reg = _reg;
    final input = _input;
    final h = reg?.handover;
    if (reg == null || input == null || h == null || _busy) return;
    final local = validateParticipantLocally(
      input,
      fields: h.fields,
      minAge: h.minAge,
      eventStartUtc: reg.event?.startsAt,
      offsetMinutes: reg.event?.utcOffsetMinutes ?? 0,
    );
    if (!input.consented) {
      local['consent'] = const FieldProblem(
        field: 'consent',
        code: 'consent_required',
      );
    }
    if (local.isNotEmpty) {
      setState(() => _problems = local);
      return;
    }
    final yes = await showFFConfirmDialog(
      context,
      title: context.tr('events.handover.confirm.title'),
      message: context
          .tr('events.handover.confirm.body')
          .replaceFirst('{old}', reg.fullName)
          .replaceFirst(
            '{new}',
            '${input.firstName.trim()} ${input.lastName.trim()}',
          ),
      confirmLabel: context.tr('events.handover.confirm.go'),
      cancelLabel: context.tr('common.cancel'),
      confirmKey: const Key('handover-confirm'),
    );
    if (!yes || !mounted) return;
    final snack = FFSnack.of(context);
    final locale = FFLocaleScope.of(context);
    final done = context.tr('events.handover.done');
    final notSent = context.tr('events.handover.notSent');
    setState(() => _busy = true);
    try {
      final res = await _api.changeEventParticipant(reg.id, {
        ...input.toJson(h.fields),
        'acceptedTerms': true,
        'consentTextVersion': h.consentText.version,
      });
      if (!mounted) return;
      final invitation = res['invitation'] is Map
          ? res['invitation'] as Map
          : const {};
      setState(() => _busy = false);
      if (invitation['sent'] == true) {
        snack.success(done);
      } else {
        snack.info(notSent);
      }
      context.canPop()
          ? context.pop(true)
          : context.go(AppRoutes.memberEventRegistrationPath(reg.id));
    } on ApiException catch (e) {
      if (!mounted) return;
      final details = e.body;
      final problems = details is Map && details['problems'] is List
          ? {
              for (final p in details['problems'] as List)
                if (p is Map)
                  (p['field']?.toString() ?? ''): FieldProblem.fromJson(p),
            }
          : <String, FieldProblem>{};
      setState(() {
        _busy = false;
        if (problems.isNotEmpty) _problems = problems;
      });
      if (problems.isEmpty) snack.error(errorMessage(locale, e));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      snack.error(errorMessage(locale, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reg = _reg;
    final h = reg?.handover;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lang = FFLocaleScope.of(context).locale.languageCode;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.tr('a11y.back'),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(
                  AppRoutes.memberEventRegistrationPath(widget.registrationId),
                ),
          icon: const Icon(FFIcons.arrowLeft),
        ),
        title: Text(context.tr('events.handover.title')),
      ),
      body: _loading
          ? const Center(child: FFSpinner())
          : _error != null
          ? FFErrorState(
              key: const Key('handover-error'),
              message: errorMessage(FFLocaleScope.of(context), _error!),
              retryLabel: context.tr('common.retry'),
              onRetry: _load,
            )
          : (reg == null || h == null || _input == null)
          ? Center(
              child: FFEmptyState(
                key: const Key('handover-unavailable'),
                icon: FFIcons.arrowLeftRight,
                title: context.tr('events.handover.unavailable.title'),
                body: context.tr('events.handover.unavailable.body'),
              ),
            )
          : ListView(
              key: const Key('handover-scroll'),
              padding: const EdgeInsets.all(FFTokens.spacingMd),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context
                              .tr('events.handover.intro')
                              .replaceFirst('{name}', reg.fullName),
                          key: const Key('handover-intro'),
                          style: tt.bodyMedium,
                        ),
                        const SizedBox(height: FFTokens.spacingXs),
                        Text(
                          context
                              .tr('events.handover.left')
                              .replaceFirst('{n}', '${h.changesLeft}')
                              .replaceFirst('{max}', '${h.maxChanges}'),
                          key: const Key('handover-left'),
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: FFTokens.spacingMd),
                        ParticipantForm(
                          index: 0,
                          total: 1,
                          participant: _input!,
                          fields: h.fields,
                          category: EventCategory(
                            id: reg.categoryId,
                            name: reg.categoryName,
                            minAge: h.minAge,
                          ),
                          ticketName: reg.ticketTypeName,
                          problems: _problems,
                          expanded: true,
                          onToggle: () {},
                          onChanged: () => setState(() {
                            if (_problems.isNotEmpty) _problems = const {};
                          }),
                          consentText: h.consentText
                              .of(consentPurchaserAuthorised)
                              .of(lang),
                        ),
                        if (_problems.containsKey('consent'))
                          Text(
                            context.tr('events.handover.consentNeeded'),
                            key: const Key('handover-consent-needed'),
                            style: tt.bodySmall?.copyWith(color: cs.error),
                          ),
                        const SizedBox(height: FFTokens.spacingMd),
                        Text(
                          context.tr('events.handover.effects'),
                          key: const Key('handover-effects'),
                          style: tt.bodySmall,
                        ),
                        const SizedBox(height: FFTokens.spacingMd),
                        FFButton(
                          key: const Key('handover-submit'),
                          label: context.tr('events.handover.submit'),
                          loading: _busy,
                          onPressed: _busy ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
