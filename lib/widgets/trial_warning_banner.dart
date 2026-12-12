import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Urgent alert strip highlighting free trials renewing within 5 days,
/// with quick actions to export an `.ics` calendar reminder or mark canceled.
class TrialWarningBanner extends StatelessWidget {
  const TrialWarningBanner({
    super.key,
    required this.expiringTrials,
    required this.onExportIcs,
    required this.onMarkCanceled,
    this.onTapTrial,
  });

  final List<SubscriptionModel> expiringTrials;
  final void Function(SubscriptionModel trial) onExportIcs;
  final void Function(SubscriptionModel trial) onMarkCanceled;
  final void Function(SubscriptionModel trial)? onTapTrial;

  @override
  Widget build(BuildContext context) {
    if (expiringTrials.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gradientColors =
        isDark ? AppTheme.trialGradientDark : AppTheme.trialGradientLight;
    final borderColor =
        AppTheme.urgentOrange.withValues(alpha: isDark ? 0.6 : 0.45);
    final titleColor =
        isDark ? const Color(0xFFFDBA74) : const Color(0xFF9A3412);

    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.urgentOrange.withValues(alpha: isDark ? 0.14 : 0.10),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.urgentOrange, AppTheme.dangerRed],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppTheme.urgentOrange
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.warning_amber_rounded,
                                color: AppTheme.urgentOrange,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Trial Danger Zone (${expiringTrials.length})',
                                    style: TextStyle(
                                      color: titleColor,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Auto-charges within 5 days unless canceled',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: titleColor.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (var i = 0; i < expiringTrials.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 14,
                              color: borderColor.withValues(alpha: 0.4),
                            ),
                          _TrialAlertRow(
                            trial: expiringTrials[i],
                            onExportIcs: () {
                              HapticFeedback.selectionClick();
                              onExportIcs(expiringTrials[i]);
                            },
                            onMarkCanceled: () {
                              HapticFeedback.mediumImpact();
                              onMarkCanceled(expiringTrials[i]);
                            },
                            onTap: onTapTrial != null
                                ? () => onTapTrial!(expiringTrials[i])
                                : null,
                          ),
                        ],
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
  }
}

class _TrialAlertRow extends StatelessWidget {
  const _TrialAlertRow({
    required this.trial,
    required this.onExportIcs,
    required this.onMarkCanceled,
    this.onTap,
  });

  final SubscriptionModel trial;
  final VoidCallback onExportIcs;
  final VoidCallback onMarkCanceled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = BillingCalculator.daysUntilRenewal(trial);
    final countdown = BillingCalculator.countdownLabel(days);
    final amountStr =
        BillingCalculator.formatCurrency(trial.amount, trial.currency);
    final brandColor = AppPresets.parseHexColor(trial.colorHex);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: brandColor.withValues(alpha: 0.16),
                  child: Icon(
                    AppPresets.iconForKey(trial.iconKey),
                    size: 16,
                    color: brandColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    trial.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$countdown • $amountStr',
                    style: const TextStyle(
                      color: AppTheme.dangerRed,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onExportIcs,
                    icon: const Icon(Icons.event_available_rounded, size: 15),
                    label: const Text('Export .ics'),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onMarkCanceled,
                    icon: const Icon(Icons.cancel_outlined, size: 15),
                    label: const Text('Mark Canceled'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.dangerRed,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
