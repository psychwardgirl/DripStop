import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/providers/subscription_provider.dart';
import 'package:drip_stop/screens/add_edit_sheet.dart';

/// Monthly renewal calendar with memoized bill mapping, colored dots,
/// spend-density highlights, and day-detail bottom sheet with quick-add.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + delta,
        1,
      );
    });
  }

  void _jumpToToday() {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
  }

  void _showDayDetailsSheet(
    BuildContext context,
    DateTime day,
    List<SubscriptionModel> bills,
    String currency,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayTotal = bills.fold(0.0, (sum, s) => sum + s.amount);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          BillingCalculator.fullWeekdayMonthDayYear.format(day),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bills.isEmpty
                              ? 'No renewals scheduled'
                              : '${bills.length} ${bills.length == 1 ? 'bill' : 'bills'} due',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      BillingCalculator.formatCurrency(dayTotal, currency),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (bills.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'All clear on this day!',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: bills.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final sub = bills[index];
                      final brandColor = AppPresets.parseHexColor(sub.colorHex);
                      return Card(
                        child: ListTile(
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            AddEditSheet.show(context, existing: sub);
                          },
                          leading: CircleAvatar(
                            backgroundColor: brandColor.withValues(alpha: 0.16),
                            child: Icon(
                              AppPresets.iconForKey(sub.iconKey),
                              color: brandColor,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            sub.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${sub.category} • ${BillingCycle.label(sub.billingCycle)}',
                          ),
                          trailing: Text(
                            BillingCalculator.formatCurrency(
                              sub.amount,
                              sub.currency,
                            ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    AddEditSheet.show(context, initialDate: day);
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    'Add bill on ${BillingCalculator.shortMonthDay.format(day)}',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthKey = (year: _focusedMonth.year, month: _focusedMonth.month);
    final monthMap = ref.watch(calendarMonthBillsProvider(monthKey));
    final primaryCurrency = ref.watch(primaryCurrencyProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final daysInMonth = BillingCalculator.daysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    final firstWeekdayOffset = (_focusedMonth.weekday + 6) % 7;
    final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

    var monthScheduledTotal = 0.0;
    for (final dayBills in monthMap.values) {
      for (final sub in dayBills) {
        monthScheduledTotal += sub.amount;
      }
    }

    final today = BillingCalculator.dateOnly(DateTime.now());
    final monthEntries = monthMap.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Renewal Calendar'),
        actions: [
          TextButton.icon(
            onPressed: _jumpToToday,
            icon: const Icon(Icons.today_rounded, size: 18),
            label: const Text('Today'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              BillingCalculator.fullMonthYear
                                  .format(_focusedMonth),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Month total: ${BillingCalculator.formatCurrency(monthScheduledTotal, primaryCurrency)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _changeMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      _WeekdayHeader('Mon'),
                      _WeekdayHeader('Tue'),
                      _WeekdayHeader('Wed'),
                      _WeekdayHeader('Thu'),
                      _WeekdayHeader('Fri'),
                      _WeekdayHeader('Sat'),
                      _WeekdayHeader('Sun'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: GridView.builder(
                      key: ValueKey(
                        '${_focusedMonth.year}_${_focusedMonth.month}',
                      ),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 0.92,
                      ),
                      itemCount: totalCells,
                      itemBuilder: (context, index) {
                        final dayNumber = index - firstWeekdayOffset + 1;
                        if (dayNumber < 1 || dayNumber > daysInMonth) {
                          return const SizedBox.shrink();
                        }

                        final cellDate = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month,
                          dayNumber,
                        );
                        final bills = monthMap[dayNumber] ?? const [];
                        final isToday = cellDate == today;
                        final isSelected = _selectedDay == cellDate;
                        final hasBills = bills.isNotEmpty;

                        return InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedDay = cellDate);
                            _showDayDetailsSheet(
                              context,
                              cellDate,
                              bills,
                              primaryCurrency,
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colorScheme.primaryContainer
                                  : isToday
                                      ? colorScheme.secondaryContainer
                                          .withValues(alpha: 0.55)
                                      : hasBills
                                          ? colorScheme.primary
                                              .withValues(alpha: 0.06)
                                          : null,
                              borderRadius: BorderRadius.circular(12),
                              border: isToday
                                  ? Border.all(
                                      color: colorScheme.primary,
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$dayNumber',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: isToday || isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? colorScheme.onPrimaryContainer
                                        : colorScheme.onSurface,
                                  ),
                                ),
                                if (hasBills)
                                  Wrap(
                                    spacing: 3,
                                    runSpacing: 2,
                                    alignment: WrapAlignment.center,
                                    children: bills.take(4).map((sub) {
                                      return Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: AppPresets.parseHexColor(
                                            sub.colorHex,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      );
                                    }).toList(),
                                  )
                                else
                                  const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Bills in ${BillingCalculator.fullMonthOnly.format(_focusedMonth)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          if (monthEntries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No active renewals scheduled for this month.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            for (final entry in monthEntries) ...[
              for (final sub in entry.value) ...[
                Card(
                  child: ListTile(
                    onTap: () => AddEditSheet.show(context, existing: sub),
                    leading: CircleAvatar(
                      backgroundColor: AppPresets.parseHexColor(sub.colorHex)
                          .withValues(alpha: 0.16),
                      child: Icon(
                        AppPresets.iconForKey(sub.iconKey),
                        color: AppPresets.parseHexColor(sub.colorHex),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      sub.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${BillingCalculator.shortMonthOnly.format(_focusedMonth)} ${entry.key} • ${BillingCycle.label(sub.billingCycle)}',
                    ),
                    trailing: Text(
                      BillingCalculator.formatCurrency(
                        sub.amount,
                        sub.currency,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
