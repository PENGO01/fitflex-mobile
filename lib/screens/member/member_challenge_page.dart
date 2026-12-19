import '../../shared/ff_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../router.dart';
import '../../shared/activity/challenge.dart';
import '../../shared/activity/gym_sharing.dart';
import '../../shared/activity/trainer_connection.dart';
import '../../shared/api_client.dart';
import '../../shared/components/components.dart';
import '../../shared/design_tokens.dart';
import '../../shared/i18n.dart';
import 'member_shell.dart';
import 'widgets/challenge_leaderboard.dart';
import 'widgets/challenge_rewards.dart';
import 'widgets/challenge_widgets.dart';

/// One challenge: what it is, who runs it, how far along you are, rewards,
/// and join / leave. For a trainer's or gym's challenge it says plainly
/// whether they can see your progress.
class MemberChallengePage extends StatefulWidget {
  const MemberChallengePage({super.key, required this.challengeId, this.now});

  final String challengeId;

  /// Injectable clock for tests.
  final DateTime? now;

  @override
  State<MemberChallengePage> createState() => _MemberChallengePageState();
}

class _MemberChallengePageState extends State<MemberChallengePage> {
  bool _busy = false;

  Future<void> _toggle(Challenge c) async {
    final api = AppScope.of(context).api;
    final data = MemberDataScope.of(context);
    final shell = context.findAncestorStateOfType<MemberShellState>();
    final messenger = ScaffoldMessenger.of(context);
    final messengerSnack = FFSnack.of(context);
    final done = context.tr(
      c.joined ? 'challenge.leftToast' : 'challenge.joinedToast',
    );
    final failed = context.tr('challenge.failed');
    final pausedText = context.tr('challenge.pausedNoJoin');
    JoinChoice? choice;
    if (!c.joined) {
      choice = await showJoinChallengeSheet(
        context,
        challenge: c,
        myGyms: data.gymSharing,
      );
      if (choice == null || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      if (c.joined) {
        await api.leaveChallenge(c.id);
      } else {
        await api.joinChallenge(
          c.id,
          teamId: choice!.teamId,
          gymId: choice.gymId,
          leaderboardOptIn: choice.leaderboardOptIn,
        );
      }
      if (shell != null) {
        await shell.refreshChallenges();
      } else {
        // Keep the screen right even without a shell (tests, previews).
        data.update(
          (d) => d.challenges = [
            for (final x in d.challenges)
              x.id == c.id
                  ? x.copyWith(
                      joined: !c.joined,
                      leaderboardOptIn: choice?.leaderboardOptIn ?? false,
                      participantCount:
                          x.participantCount + (c.joined ? -1 : 1),
                    )
                  : x,
          ],
        );
      }
      messengerSnack.success(done);
    } on ApiException catch (e) {
      // Paused while it was on screen: say so, and let the list catch up.
      final paused = e.code == 'challenge_paused';
      messenger.showSnackBar(
        SnackBar(content: Text(paused ? pausedText : failed)),
      );
      if (paused) await shell?.refreshChallenges();
    } catch (_) {
      messengerSnack.error(failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Null for FitFlex/corporate (who never see individuals); otherwise
  /// whether this trainer or gym can see the member's progress.
  bool? _creatorSees(MemberData data, Challenge c) {
    switch (c.creatorType) {
      case ChallengeCreator.trainer:
        return data.trainerConnections.any(
          (x) =>
              x.trainerId == c.creatorId &&
              x.status == TrainerConnectionStatus.active &&
              x.permissions.has(TrainerPermission.challenges),
        );
      case ChallengeCreator.gym:
        return data.gymSharing.any(
          (g) =>
              g.gym.id == c.creatorId &&
              g.permissions.contains(GymPermission.challenges),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = MemberDataScope.of(context);
    final now = widget.now ?? DateTime.now();
    final c = data.challenges
        .where((x) => x.id == widget.challengeId)
        .firstOrNull;
    final back = Align(
      alignment: Alignment.centerLeft,
      child: FFButton(
        label: context.tr('activity.title'),
        onPressed: () => context.go(AppRoutes.memberActivity),
        variant: FFButtonVariant.ghost,
        size: FFButtonSize.sm,
        icon: FFIcons.arrowLeft,
      ),
    );
    if (c == null) {
      return ListView(
        padding: const EdgeInsets.all(FFTokens.spacingLg),
        children: [
          back,
          if (!data.challengesLoaded)
            const Center(child: FFSpinner(size: 32))
          else
            FFEmptyState(title: context.tr('challenge.notFound')),
        ],
      );
    }
    final progress = c.joined
        ? challengeProgress(c, data.activities, checkIns: data.checkInMoments)
        : null;
    final sees = _creatorSees(data, c);
    final dates =
        '${DateFormat('d MMM').format(c.startDate)} – ${DateFormat('d MMM yyyy').format(c.endDate)}';
    final open =
        c.phase == ChallengePhase.active || c.phase == ChallengePhase.upcoming;

    return ListView(
      key: const Key('challenge-detail'),
      padding: const EdgeInsets.all(FFTokens.spacingLg),
      children: [
        back,
        ChallengeCard(
          challenge: c,
          progress: progress,
          now: now,
          showView: false,
        ),
        if (c.description != null)
          Padding(
            padding: const EdgeInsets.only(top: FFTokens.spacingSm),
            child: Text(c.description!, style: theme.textTheme.bodyLarge),
          ),
        FFSectionTitle(context.tr('challenge.details')),
        FFCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Line(
                FFIcons.flag,
                '${context.tr('challenge.goal')}: ${challengeTargetText(context, c.type, c.target)}',
              ),
              _Line(FFIcons.calendar, dates),
              _Line(
                FFIcons.info,
                context.tr('challenge.how.${c.type.wire}'),
              ),
              _Line(
                FFIcons.usersRound,
                context
                    .tr('challenge.participants')
                    .replaceAll('{n}', '${c.participantCount}'),
              ),
            ],
          ),
        ),
        if (c.joined)
          ChallengeEarnedRewards(key: ValueKey('earned-${c.id}'), challenge: c),
        if (c.rewardItems.isNotEmpty) ...[
          FFSectionTitle(context.tr('challenge.rewards')),
          ChallengeRewardsOffered(challenge: c),
        ],
        if (c.joined && c.phase != ChallengePhase.cancelled)
          ChallengeLeaderboardSection(
            key: ValueKey('lb-${c.id}-${c.leaderboardOptIn}'),
            challenge: c,
          ),
        if (!c.joined && c.mode.hasTeams)
          Padding(
            padding: const EdgeInsets.only(top: FFTokens.spacingSm),
            child: Text(
              context.tr('leaderboard.mode.${c.mode.wire}'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (sees != null)
          FFCard(
            key: const Key('challenge-privacy'),
            margin: const EdgeInsets.only(top: FFTokens.spacingMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  sees ? FFIcons.eye : FFIcons.lock,
                  size: 18,
                ),
                const SizedBox(width: FFTokens.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context
                            .tr(
                              sees
                                  ? 'challenge.creatorSees'
                                  : 'challenge.creatorDoesNotSee',
                            )
                            .replaceAll('{name}', c.creatorName ?? ''),
                        style: theme.textTheme.bodySmall,
                      ),
                      TextButton(
                        key: const Key('challenge-sharing-link'),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () =>
                            context.go(AppRoutes.memberActivitySharing),
                        child: Text(context.tr('challenge.changeSharing')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: FFTokens.spacingLg),
        if (open || c.joined)
          SizedBox(
            width: double.infinity,
            child: c.joined
                ? FFButton(
                    key: const Key('challenge-leave'),
                    label: context.tr('challenge.leave'),
                    onPressed: _busy ? null : () => _toggle(c),
                    variant: FFButtonVariant.secondary,
                  )
                : FFButton(
                    key: const Key('challenge-join'),
                    label: context.tr('challenge.join'),
                    onPressed: _busy ? null : () => _toggle(c),
                  ),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: FFTokens.spacingXs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: FFTokens.spacingSm),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
