import '../../shared/ff_icons.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/design_tokens.dart';
import '../../shared/formatters.dart';
import '../../shared/i18n.dart';
import 'owner_shell.dart';
import 'widgets/latest_checkins_card.dart';

/// Owner — view check-ins for a specific gym (or all checkins in active gym if loaded as tab).
class OwnerCheckinsPage extends StatefulWidget {
  const OwnerCheckinsPage({super.key, this.gymId});

  final String? gymId;

  @override
  State<OwnerCheckinsPage> createState() => _OwnerCheckinsPageState();
}

class _OwnerCheckinsPageState extends State<OwnerCheckinsPage> {
  DateTime? _statsFrom;
  DateTime? _statsTo;

  Future<void> _pickStatsRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: (_statsFrom != null && _statsTo != null)
          ? DateTimeRange(start: _statsFrom!, end: _statsTo!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _statsFrom = DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        );
        _statsTo = DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
          23,
          59,
          59,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    OwnerData? data;
    try {
      data = OwnerDataScope.of(context);
    } catch (_) {
      // ignore
    }

    final activeGymId =
        widget.gymId ??
        data?.activeGymId ??
        (data?.ownerGyms.isNotEmpty == true
            ? data!.ownerGyms.first['id']?.toString()
            : null);

    final rangeLabel = (_statsFrom != null && _statsTo != null)
        ? '${context.localDate(_statsFrom)} → ${context.localDate(_statsTo)}'
        : context.tr('owner.allTime');

    final bool isTab = widget.gymId == null;

    Widget buildBody() {
      if (activeGymId == null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(FFTokens.spacingLg),
            child: FFEmptyState(
              title: context.tr('owner.noCheckins'),
              body: context.tr('owner.notApprovedYet'),
            ),
          ),
        );
      }

      return ListView(
        padding: const EdgeInsets.all(FFTokens.spacingLg),
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickStatsRange,
                  icon: const Icon(FFIcons.calendarRange, size: 18),
                  label: Text(rangeLabel, overflow: TextOverflow.ellipsis),
                ),
              ),
              if (_statsFrom != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: context.tr('owner.clearFilter'),
                  icon: const Icon(FFIcons.x),
                  onPressed: () => setState(() {
                    _statsFrom = null;
                    _statsTo = null;
                  }),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<dynamic>>(
            future: AppScope.of(context).api.ownerGymCheckins(activeGymId),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: FFSpinner(size: 32));
              }
              var items = (snap.data ?? []).cast<Map<String, dynamic>>();
              if (_statsFrom != null && _statsTo != null) {
                // Days are the owner's days (EAT), not UTC: a 22:30Z
                // check-in belongs to the next morning here.
                final from = _statsFrom!;
                final toExclusive = DateTime(
                  _statsTo!.year,
                  _statsTo!.month,
                  _statsTo!.day + 1,
                );
                items = items.where((c) {
                  final at = localDateTime(c['timestamp']);
                  if (at == null) return false;
                  return !at.isBefore(from) && at.isBefore(toExclusive);
                }).toList();
              }
              if (items.isEmpty) {
                return FFCard(
                  child: Text(
                    context.tr('owner.noCheckins'),
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FFMetricCard(
                          label: context.tr('owner.checkins'),
                          value: '${items.length}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...items.take(50).map((c) {
                    final name = checkinVisitorLabel(c);
                    final publicId = c['memberPublicId']?.toString() ?? '';
                    final at = DateTime.tryParse(
                      c['timestamp']?.toString() ?? '',
                    )?.toLocal();
                    // Swahili reads "5:30 jioni", not 24-hour time.
                    final when = at == null
                        ? (c['timestamp']?.toString() ?? '')
                        : context.localDayTime(at);
                    // A name leads when there is one; the public ID stays
                    // visible so staff can still match it to the Members list.
                    final hasName =
                        (c['displayName']?.toString().trim() ?? '')
                            .isNotEmpty &&
                        publicId.isNotEmpty;
                    return FFActionTile(
                      icon: FFIcons.circleCheck,
                      title: name,
                      subtitle: [
                        if (hasName) publicId,
                        checkinPlanLabel(context, c),
                        when,
                      ].join(' · '),
                      onTap: () {},
                    );
                  }),
                ],
              );
            },
          ),
        ],
      );
    }

    if (isTab) {
      return buildBody();
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('owner.gymCheckins'))),
      body: buildBody(),
    );
  }
}
