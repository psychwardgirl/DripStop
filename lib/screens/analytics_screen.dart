import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/services/export_service.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/providers/subscription_provider.dart';
import 'package:drip_stop/screens/tutorial_screen.dart';

/// Category spend donut chart (Monthly vs Annualized), summary insight cards
/// (including Paused & Canceled Savings), offline JSON backup export/import,
/// and interactive tutorial replay.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _annualized = false;
  int _touchedIndex = -1;

  Future<void> _exportJsonBackup(List<SubscriptionModel> items) async {
    HapticFeedback.selectionClick();
    try {
      final path = await ExportService.exportJsonBackup(items);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup saved: ${p.basename(path)}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e')),
      );
    }
  }

  Future<void> _openImportSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ImportBackupSheet(
        onImported: (count) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Imported $count ${count == 1 ? 'subscription' : 'subscriptions'}.',
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(subscriptionProvider.select((s) => s.items));
    final primaryCurrency = ref.watch(primaryCurrencyProvider);
    final inactiveSavings = ref.watch(inactiveMonthlySavingsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final breakdown = BillingCalculator.categorySpendBreakdown(
      items,
      annualized: _annualized,
    );
    final totalSpend = breakdown.values.fold(0.0, (a, b) => a + b);
    final mostExpensive = BillingCalculator.mostExpensiveSubscription(items);
    final averageMonthly = BillingCalculator.averageMonthlySpend(items);
    final trialRisk = BillingCalculator.annualizedTrialRisk(items);
    final entries = breakdown.entries.toList();

    final selectedEntry =
        (_touchedIndex >= 0 && _touchedIndex < entries.length)
            ? entries[_touchedIndex]
            : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spend Analytics'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Center(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.calendar_view_month_rounded, size: 18),
                  label: Text('Monthly'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.date_range_rounded, size: 18),
                  label: Text('Annualized'),
                ),
              ],
              selected: {_annualized},
              onSelectionChanged: (set) {
                HapticFeedback.selectionClick();
                setState(() {
                  _annualized = set.first;
                  _touchedIndex = -1;
                });
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.pie_chart_outline_rounded,
                            size: 48,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No active spend to visualize',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add an active subscription or trial to inspect category breakdown.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _annualized
                              ? 'Annualized Category Breakdown'
                              : 'Monthly Category Breakdown',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        RepaintBoundary(
                          child: SizedBox(
                            height: 224,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                PieChart(
                                  duration:
                                      const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                  PieChartData(
                                    pieTouchData: PieTouchData(
                                      touchCallback: (event, response) {
                                        setState(() {
                                          if (!event
                                                  .isInterestedForInteractions ||
                                              response == null ||
                                              response.touchedSection == null) {
                                            _touchedIndex = -1;
                                            return;
                                          }
                                          _touchedIndex = response
                                              .touchedSection!
                                              .touchedSectionIndex;
                                        });
                                      },
                                    ),
                                    borderData: FlBorderData(show: false),
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 62,
                                    sections: List.generate(entries.length, (i) {
                                      final entry = entries[i];
                                      final isTouched = i == _touchedIndex;
                                      final pct = totalSpend > 0
                                          ? (entry.value / totalSpend) * 100
                                          : 0.0;
                                      return PieChartSectionData(
                                        color: AppTheme.colorForCategory(
                                          entry.key,
                                        ),
                                        value: entry.value,
                                        title: pct >= 8
                                            ? '${pct.toStringAsFixed(0)}%'
                                            : '',
                                        radius: isTouched ? 52 : 44,
                                        titleStyle: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      selectedEntry?.key ??
                                          (_annualized
                                              ? 'Annual Total'
                                              : 'Monthly Total'),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      BillingCalculator.formatCurrency(
                                        selectedEntry?.value ?? totalSpend,
                                        primaryCurrency,
                                      ),
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final entry in entries) ...[
                          _CategoryLegendRow(
                            category: entry.key,
                            amount: entry.value,
                            total: totalSpend,
                            currencyCode: primaryCurrency,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Insights',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _InsightCard(
            icon: Icons.trending_up_rounded,
            accentColor: AppTheme.urgentOrange,
            title: 'Most Expensive Subscription',
            value: mostExpensive != null
                ? '${mostExpensive.name} (${BillingCalculator.formatCurrency(BillingCalculator.monthlyEquivalent(mostExpensive), mostExpensive.currency)}/mo)'
                : 'None',
            subtitle: mostExpensive != null
                ? '${BillingCalculator.formatCurrency(BillingCalculator.yearlyEquivalent(mostExpensive), mostExpensive.currency)} annualized'
                : 'Add an active subscription to see top spend',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _InsightCard(
                  icon: Icons.calculate_rounded,
                  accentColor: colorScheme.primary,
                  title: 'Avg Monthly Spend',
                  value: BillingCalculator.formatCurrency(
                    averageMonthly,
                    primaryCurrency,
                  ),
                  subtitle: 'Per active bill',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InsightCard(
                  icon: Icons.warning_amber_rounded,
                  accentColor: AppTheme.dangerRed,
                  title: 'Annualized Trial Risk',
                  value: BillingCalculator.formatCurrency(
                    trialRisk,
                    primaryCurrency,
                  ),
                  subtitle: 'If all trials convert',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InsightCard(
            icon: Icons.savings_rounded,
            accentColor: AppTheme.successTeal,
            title: 'Paused & Canceled Savings',
            value:
                '${BillingCalculator.formatCurrency(inactiveSavings, primaryCurrency)}/mo',
            subtitle:
                '${BillingCalculator.formatCurrency(inactiveSavings * 12, primaryCurrency)}/yr kept in your pocket',
          ),
          const SizedBox(height: 20),
          Text(
            'Offline Backup & Restore',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '100% local data portability. Export a JSON snapshot via Android Share or restore from saved backups.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _exportJsonBackup(items),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Export JSON Backup'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openImportSheet,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Import JSON Backup'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Help & About',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 36,
                          height: 36,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DripStop v1.0.0',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '100% Offline • Local SQLite Storage',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        TutorialScreen.show(context);
                      },
                      icon: const Icon(Icons.school_outlined, size: 18),
                      label: const Text('Replay Interactive Tutorial'),
                    ),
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

class _CategoryLegendRow extends StatelessWidget {
  const _CategoryLegendRow({
    required this.category,
    required this.amount,
    required this.total,
    required this.currencyCode,
  });

  final String category;
  final double amount;
  final double total;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppTheme.colorForCategory(category);
    final ratio = total > 0 ? (amount / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${(ratio * 100).toStringAsFixed(0)}% • ${BillingCalculator.formatCurrency(amount, currencyCode)}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            color: color,
            backgroundColor: color.withValues(alpha: 0.14),
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImportBackupSheet extends ConsumerStatefulWidget {
  const _ImportBackupSheet({required this.onImported});

  final void Function(int count) onImported;

  @override
  ConsumerState<_ImportBackupSheet> createState() => _ImportBackupSheetState();
}

class _ImportBackupSheetState extends ConsumerState<_ImportBackupSheet> {
  final TextEditingController _jsonController = TextEditingController();
  late final Future<List<FileSystemEntity>> _backupsFuture;
  bool _replaceExisting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _backupsFuture = ExportService.listLocalBackups().catchError(
      (_) => const <FileSystemEntity>[],
    );
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _performImport(String rawJson) async {
    try {
      final parsed = ExportService.decodeBackupJson(rawJson);
      final count = await ref
          .read(subscriptionProvider.notifier)
          .importSubscriptions(
            parsed,
            replaceExisting: _replaceExisting,
          );
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      Navigator.of(context).pop();
      widget.onImported(count);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Import JSON Backup',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Restore from a previously saved local backup or paste JSON from your clipboard.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Merge')),
                ButtonSegment(value: true, label: Text('Replace All')),
              ],
              selected: {_replaceExisting},
              onSelectionChanged: (s) {
                setState(() => _replaceExisting = s.first);
              },
            ),
            FutureBuilder<List<FileSystemEntity>>(
              future: _backupsFuture,
              builder: (_, snapshot) {
                final localBackups = snapshot.data ?? const [];
                if (localBackups.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Saved Local Backups',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...localBackups.take(5).map((file) {
                      final fileName = p.basename(file.path);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.description_outlined),
                          title: Text(
                            fileName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              final content =
                                  await ExportService.readBackupFile(file.path);
                              await _performImport(content);
                            },
                            child: const Text('Restore'),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Or Paste Backup JSON',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData(
                      Clipboard.kTextPlain,
                    );
                    if (data?.text != null && mounted) {
                      _jsonController.text = data!.text!;
                      setState(() => _errorText = null);
                    }
                  },
                  icon: const Icon(Icons.content_paste_rounded, size: 16),
                  label: const Text('Paste'),
                ),
              ],
            ),
            TextField(
              controller: _jsonController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: '{"app": "DripStop", "subscriptions": [...]}',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => _performImport(_jsonController.text),
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Import JSON'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
