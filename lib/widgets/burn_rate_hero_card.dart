import 'package:flutter/material.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';

/// High-contrast animated Material 3 fintech hero card displaying Monthly Burn Rate,
/// Projected Annual Cost, daily average micro-pill, and the 7-day upcoming total pill.
class BurnRateHeroCard extends StatelessWidget {
  const BurnRateHeroCard({
    super.key,
    required this.monthlyBurn,
    required this.yearlyBurn,
    required this.dueIn7Days,
    required this.dueIn7DaysCount,
    required this.currencyCode,
    required this.activeCount,
    this.dailyBurn,
  });

  final double monthlyBurn;
  final double yearlyBurn;
  final double dueIn7Days;
  final int dueIn7DaysCount;
  final String currencyCode;
  final int activeCount;
  final double? dailyBurn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gradientColors =
        isDark ? AppTheme.heroGradientDark : AppTheme.heroGradientLight;
    final computedDaily = dailyBurn ?? (monthlyBurn / 30.4375);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4F46E5)
                  .withValues(alpha: isDark ? 0.24 : 0.30),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradientColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -42,
                right: -28,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.brandCyan.withValues(alpha: 0.24),
                        AppTheme.brandCyan.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -55,
                left: -30,
                child: Container(
                  width: 145,
                  height: 145,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF818CF8).withValues(alpha: 0.24),
                        const Color(0xFF818CF8).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.offline_bolt_rounded,
                                  size: 14,
                                  color: AppTheme.brandCyan,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$activeCount active ${activeCount == 1 ? 'bill' : 'bills'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: dueIn7Days > 0
                                  ? AppTheme.urgentOrange
                                      .withValues(alpha: 0.94)
                                  : Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  dueIn7DaysCount > 0
                                      ? 'Due in 7d: ${BillingCalculator.formatCurrency(dueIn7Days, currencyCode)} ($dueIn7DaysCount)'
                                      : 'Due in 7d: ${BillingCalculator.formatCurrency(0, currencyCode)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _AnimatedMetricColumn(
                            label: 'Monthly Burn Rate',
                            targetValue: monthlyBurn,
                            currencyCode: currencyCode,
                            subtitle:
                                '~${BillingCalculator.formatCurrency(computedDaily, currencyCode)} / day',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 58,
                          color: Colors.white.withValues(alpha: 0.2),
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        Expanded(
                          child: _AnimatedMetricColumn(
                            label: 'Projected Annual',
                            targetValue: yearlyBurn,
                            currencyCode: currencyCode,
                            subtitle: 'Estimated / yr',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedMetricColumn extends StatelessWidget {
  const _AnimatedMetricColumn({
    required this.label,
    required this.targetValue,
    required this.currencyCode,
    required this.subtitle,
  });

  final String label;
  final double targetValue;
  final String currencyCode;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.82),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetValue),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                BillingCalculator.formatCurrency(animatedValue, currencyCode),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
