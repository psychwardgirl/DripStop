import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Polished card displaying a subscription with a brand accent bar, icon squircle,
/// cycle & status chips, countdown pill, formatted price, and swipe/menu actions.
class SubscriptionTile extends StatelessWidget {
  const SubscriptionTile({
    super.key,
    required this.subscription,
    required this.onTap,
    required this.onTogglePause,
    required this.onExportIcs,
    required this.onMarkCanceled,
    required this.onDelete,
  });

  final SubscriptionModel subscription;
  final VoidCallback onTap;
  final VoidCallback onTogglePause;
  final VoidCallback onExportIcs;
  final VoidCallback onMarkCanceled;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brandColor = AppPresets.parseHexColor(subscription.colorHex);
    final nextDate = BillingCalculator.nextRenewalDate(subscription);
    final daysLeft = BillingCalculator.daysUntilRenewal(subscription);
    final isUrgent = subscription.isActiveForBurn && daysLeft <= 3;
    final isPausedOrCanceled = !subscription.isActiveForBurn;

    final countdownText = isPausedOrCanceled
        ? SubscriptionStatus.label(subscription.status)
        : BillingCalculator.countdownLabel(daysLeft);

    final badgeBg = isPausedOrCanceled
        ? colorScheme.surfaceContainerHighest
        : isUrgent
            ? AppTheme.urgentOrange.withValues(alpha: 0.16)
            : colorScheme.primaryContainer.withValues(alpha: 0.65);

    final badgeFg = isPausedOrCanceled
        ? colorScheme.onSurfaceVariant
        : isUrgent
            ? AppTheme.urgentOrange
            : colorScheme.onPrimaryContainer;

    final tileContent = Opacity(
      opacity: isPausedOrCanceled ? 0.72 : 1.0,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  color: isPausedOrCanceled
                      ? colorScheme.outlineVariant
                      : brandColor,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: brandColor.withValues(
                              alpha: isPausedOrCanceled ? 0.08 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: brandColor.withValues(
                                alpha: isPausedOrCanceled ? 0.12 : 0.28,
                              ),
                            ),
                          ),
                          child: Icon(
                            AppPresets.iconForKey(subscription.iconKey),
                            color: isPausedOrCanceled
                                ? colorScheme.onSurfaceVariant
                                : brandColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      subscription.name,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        decoration: subscription.status ==
                                                SubscriptionStatus.canceled
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (subscription.isTrial) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.urgentOrange
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'TRIAL',
                                        style: TextStyle(
                                          color: AppTheme.urgentOrange,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHighest
                                          .withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      BillingCycle.label(
                                        subscription.billingCycle,
                                      ),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      countdownText,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: badgeFg,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (!isPausedOrCanceled)
                                    Text(
                                      BillingCalculator.shortMonthDay
                                          .format(nextDate),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              BillingCalculator.formatCurrency(
                                subscription.amount,
                                subscription.currency,
                              ),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isPausedOrCanceled
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              BillingCycle.shortLabel(
                                subscription.billingCycle,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.more_vert_rounded,
                            size: 20,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                onTap();
                              case 'pause':
                                onTogglePause();
                              case 'ics':
                                onExportIcs();
                              case 'cancel':
                                onMarkCanceled();
                              case 'delete':
                                onDelete();
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.edit_outlined, size: 18),
                                title: Text('Edit'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'pause',
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  isPausedOrCanceled
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  size: 18,
                                ),
                                title: Text(
                                  isPausedOrCanceled ? 'Resume' : 'Pause',
                                ),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'ics',
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  Icons.event_available_rounded,
                                  size: 18,
                                ),
                                title: Text('Export .ics'),
                              ),
                            ),
                            if (subscription.status !=
                                SubscriptionStatus.canceled)
                              const PopupMenuItem(
                                value: 'cancel',
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.cancel_outlined,
                                    size: 18,
                                  ),
                                  title: Text('Mark Canceled'),
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppTheme.dangerRed,
                                ),
                                title: Text(
                                  'Delete',
                                  style: TextStyle(color: AppTheme.dangerRed),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (subscription.id == null) {
      return tileContent;
    }

    return Dismissible(
      key: ValueKey('sub_${subscription.id}'),
      background: Container(
        decoration: BoxDecoration(
          color: AppTheme.urgentOrange.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(
              isPausedOrCanceled
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded,
              color: AppTheme.urgentOrange,
            ),
            const SizedBox(width: 8),
            Text(
              isPausedOrCanceled ? 'Resume' : 'Pause',
              style: const TextStyle(
                color: AppTheme.urgentOrange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: AppTheme.dangerRed.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Delete',
              style: TextStyle(
                color: AppTheme.dangerRed,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.lightImpact();
        if (direction == DismissDirection.startToEnd) {
          onTogglePause();
          return false;
        }
        onDelete();
        return false;
      },
      child: tileContent,
    );
  }
}
