import 'package:intl/intl.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Pure, deterministic engine for renewal dates, month-end rollovers,
/// burn-rate normalization, and spending analytics.
class BillingCalculator {
  BillingCalculator._();

  /// Strips time components to midnight local date.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Returns the number of days in [month] of [year].
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Adds [monthsToAdd] to [anchor] while clamping the day of month to the
  /// target month's length (e.g., Jan 31 + 1 month -> Feb 28 or Feb 29).
  static DateTime addMonthsSafe(DateTime anchor, int monthsToAdd) {
    final zeroBasedMonth = (anchor.month - 1) + monthsToAdd;
    final targetYear = anchor.year + (zeroBasedMonth ~/ 12);
    final normalizedMonthZero = zeroBasedMonth % 12;
    final targetMonth = normalizedMonthZero + 1;
    final maxDay = daysInMonth(targetYear, targetMonth);
    final clampedDay = anchor.day > maxDay ? maxDay : anchor.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  /// Computes the next upcoming renewal date for [sub] relative to [now].
  ///
  /// Uses [sub.startDate] as the billing anchor so repeated renewals preserve
  /// the original day-of-month (e.g., Jan 31 -> Feb 28 -> Mar 31).
  static DateTime nextRenewalDate(SubscriptionModel sub, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final anchor = dateOnly(sub.startDate);

    if (!anchor.isBefore(today)) {
      return anchor;
    }

    switch (sub.billingCycle) {
      case BillingCycle.weekly:
        final utcToday = DateTime.utc(today.year, today.month, today.day);
        final utcAnchor = DateTime.utc(anchor.year, anchor.month, anchor.day);
        final diffDays = utcToday.difference(utcAnchor).inDays;
        final weeks = (diffDays + 6) ~/ 7;
        return DateTime(anchor.year, anchor.month, anchor.day + weeks * 7);

      case BillingCycle.quarterly:
        var quarters =
            ((today.year - anchor.year) * 12 + (today.month - anchor.month)) ~/ 3;
        if (quarters < 0) quarters = 0;
        var candidate = addMonthsSafe(anchor, quarters * 3);
        while (candidate.isBefore(today)) {
          quarters += 1;
          candidate = addMonthsSafe(anchor, quarters * 3);
        }
        return candidate;

      case BillingCycle.yearly:
        var years = today.year - anchor.year;
        if (years < 0) years = 0;
        var candidate = addMonthsSafe(anchor, years * 12);
        while (candidate.isBefore(today)) {
          years += 1;
          candidate = addMonthsSafe(anchor, years * 12);
        }
        return candidate;

      case BillingCycle.monthly:
      case BillingCycle.trial:
      default:
        var months =
            (today.year - anchor.year) * 12 + (today.month - anchor.month);
        if (months < 0) months = 0;
        var candidate = addMonthsSafe(anchor, months);
        while (candidate.isBefore(today)) {
          months += 1;
          candidate = addMonthsSafe(anchor, months);
        }
        return candidate;
    }
  }

  /// Returns whole calendar days until the next renewal date (0 = today).
  static int daysUntilRenewal(SubscriptionModel sub, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final next = nextRenewalDate(sub, now: today);
    final utcToday = DateTime.utc(today.year, today.month, today.day);
    final utcNext = DateTime.utc(next.year, next.month, next.day);
    return utcNext.difference(utcToday).inDays;
  }

  /// Returns all renewal dates for [sub] that fall within [year]/[month].
  static List<DateTime> occurrencesInMonth(
    SubscriptionModel sub,
    int year,
    int month, {
    bool includeInactive = false,
  }) {
    if (!includeInactive && !sub.isActiveForBurn) {
      return const [];
    }

    final anchor = dateOnly(sub.startDate);
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month, daysInMonth(year, month));

    if (anchor.isAfter(monthEnd)) {
      return const [];
    }

    final results = <DateTime>[];

    switch (sub.billingCycle) {
      case BillingCycle.weekly:
        final utcMonthStart = DateTime.utc(year, month, 1);
        final utcAnchor = DateTime.utc(anchor.year, anchor.month, anchor.day);
        int k = 0;
        if (anchor.isBefore(monthStart)) {
          final diffDays = utcMonthStart.difference(utcAnchor).inDays;
          k = (diffDays + 6) ~/ 7;
        }
        var current = DateTime(anchor.year, anchor.month, anchor.day + k * 7);
        while (!current.isAfter(monthEnd)) {
          if (!current.isBefore(monthStart) && !current.isBefore(anchor)) {
            results.add(current);
          }
          k += 1;
          current = DateTime(anchor.year, anchor.month, anchor.day + k * 7);
        }
        return results;

      case BillingCycle.monthly:
        final monthsDiff = (year - anchor.year) * 12 + (month - anchor.month);
        if (monthsDiff >= 0) {
          final candidate = addMonthsSafe(anchor, monthsDiff);
          if (candidate.year == year && candidate.month == month) {
            results.add(candidate);
          }
        }
        return results;

      case BillingCycle.trial:
        if (anchor.year == year && anchor.month == month) {
          results.add(anchor);
        } else if (anchor.isBefore(monthStart)) {
          final next = nextRenewalDate(sub, now: monthStart);
          if (next.year == year && next.month == month) {
            results.add(next);
          }
        }
        return results;

      case BillingCycle.quarterly:
        final monthsDiff = (year - anchor.year) * 12 + (month - anchor.month);
        if (monthsDiff >= 0 && monthsDiff % 3 == 0) {
          final candidate = addMonthsSafe(anchor, monthsDiff);
          if (candidate.year == year && candidate.month == month) {
            results.add(candidate);
          }
        }
        return results;

      case BillingCycle.yearly:
        final yearsDiff = year - anchor.year;
        if (yearsDiff >= 0 && month == anchor.month) {
          final candidate = addMonthsSafe(anchor, yearsDiff * 12);
          if (candidate.year == year && candidate.month == month) {
            results.add(candidate);
          }
        }
        return results;

      default:
        return results;
    }
  }

  /// Monthly normalized cost for [sub] (0.0 if paused or canceled).
  static double monthlyEquivalent(SubscriptionModel sub) {
    if (!sub.isActiveForBurn) return 0.0;
    switch (sub.billingCycle) {
      case BillingCycle.weekly:
        return sub.amount * 4.333;
      case BillingCycle.monthly:
      case BillingCycle.trial:
        return sub.amount;
      case BillingCycle.quarterly:
        return sub.amount / 3.0;
      case BillingCycle.yearly:
        return sub.amount / 12.0;
      default:
        return sub.amount;
    }
  }

  /// Annualized normalized cost for [sub] (0.0 if paused or canceled).
  static double yearlyEquivalent(SubscriptionModel sub) {
    if (!sub.isActiveForBurn) return 0.0;
    switch (sub.billingCycle) {
      case BillingCycle.weekly:
        return sub.amount * 52.0;
      case BillingCycle.monthly:
      case BillingCycle.trial:
        return sub.amount * 12.0;
      case BillingCycle.quarterly:
        return sub.amount * 4.0;
      case BillingCycle.yearly:
        return sub.amount;
      default:
        return sub.amount * 12.0;
    }
  }

  static double totalMonthlyBurn(List<SubscriptionModel> subscriptions) {
    return subscriptions.fold(0.0, (sum, s) => sum + monthlyEquivalent(s));
  }

  static double totalYearlyBurn(List<SubscriptionModel> subscriptions) {
    return subscriptions.fold(0.0, (sum, s) => sum + yearlyEquivalent(s));
  }

  /// Total amount due across active/trial items renewing within [days] (inclusive).
  static double amountDueWithinDays(
    List<SubscriptionModel> subscriptions, {
    int days = 7,
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    var total = 0.0;
    for (final sub in subscriptions) {
      if (!sub.isActiveForBurn) continue;
      final remaining = daysUntilRenewal(sub, now: today);
      if (remaining >= 0 && remaining <= days) {
        total += sub.amount;
      }
    }
    return total;
  }

  static int countDueWithinDays(
    List<SubscriptionModel> subscriptions, {
    int days = 7,
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    var count = 0;
    for (final sub in subscriptions) {
      if (!sub.isActiveForBurn) continue;
      final remaining = daysUntilRenewal(sub, now: today);
      if (remaining >= 0 && remaining <= days) {
        count += 1;
      }
    }
    return count;
  }

  /// Trials expiring within [days] (default 5), sorted earliest first.
  static List<SubscriptionModel> trialsEndingWithinDays(
    List<SubscriptionModel> subscriptions, {
    int days = 5,
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final expiring = subscriptions.where((sub) {
      if (!sub.isTrial) return false;
      final remaining = daysUntilRenewal(sub, now: today);
      return remaining >= 0 && remaining <= days;
    }).toList();

    expiring.sort(
      (a, b) => daysUntilRenewal(a, now: today)
          .compareTo(daysUntilRenewal(b, now: today)),
    );
    return expiring;
  }

  /// Total annualized spend at risk from all active free trials if not canceled.
  static double annualizedTrialRisk(List<SubscriptionModel> subscriptions) {
    return subscriptions
        .where((s) => s.isTrial)
        .fold(0.0, (sum, s) => sum + yearlyEquivalent(s));
  }

  /// Spend share grouped by category (monthly or annualized).
  static Map<String, double> categorySpendBreakdown(
    List<SubscriptionModel> subscriptions, {
    bool annualized = false,
  }) {
    final totals = <String, double>{};
    for (final sub in subscriptions) {
      if (!sub.isActiveForBurn) continue;
      final value =
          annualized ? yearlyEquivalent(sub) : monthlyEquivalent(sub);
      if (value <= 0) continue;
      totals[sub.category] = (totals[sub.category] ?? 0.0) + value;
    }
    final sortedEntries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map<String, double>.fromEntries(sortedEntries);
  }

  /// Highest normalized monthly-equivalent active subscription.
  static SubscriptionModel? mostExpensiveSubscription(
    List<SubscriptionModel> subscriptions,
  ) {
    SubscriptionModel? top;
    var topMonthly = -1.0;
    for (final sub in subscriptions) {
      if (!sub.isActiveForBurn) continue;
      final monthly = monthlyEquivalent(sub);
      if (monthly > topMonthly) {
        topMonthly = monthly;
        top = sub;
      }
    }
    return top;
  }

  static double averageMonthlySpend(List<SubscriptionModel> subscriptions) {
    final active = subscriptions.where((s) => s.isActiveForBurn).toList();
    if (active.isEmpty) return 0.0;
    return totalMonthlyBurn(active) / active.length;
  }

  /// Normalized daily cost based on average month length (`30.4375` days).
  static double dailyEquivalentBurn(List<SubscriptionModel> subscriptions) {
    return totalMonthlyBurn(subscriptions) / 30.4375;
  }

  /// Monthly recurring spend saved from paused and canceled subscriptions.
  static double monthlySavingsFromInactive(
    List<SubscriptionModel> subscriptions,
  ) {
    var saved = 0.0;
    for (final sub in subscriptions) {
      if (sub.isActiveForBurn) continue;
      switch (sub.billingCycle) {
        case BillingCycle.weekly:
          saved += sub.amount * 4.333;
        case BillingCycle.monthly:
        case BillingCycle.trial:
          saved += sub.amount;
        case BillingCycle.quarterly:
          saved += sub.amount / 3.0;
        case BillingCycle.yearly:
          saved += sub.amount / 12.0;
      }
    }
    return saved;
  }

  /// Most common currency among active items, falling back to `'USD'`.
  static String primaryCurrency(List<SubscriptionModel> subscriptions) {
    final counts = <String, int>{};
    for (final sub in subscriptions) {
      if (!sub.isActiveForBurn) continue;
      counts[sub.currency] = (counts[sub.currency] ?? 0) + 1;
    }
    if (counts.isEmpty) {
      return subscriptions.isNotEmpty ? subscriptions.first.currency : 'USD';
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  static final Map<String, NumberFormat> _currencyFormatters = {};
  static final DateFormat shortMonthDay = DateFormat('MMM d');
  static final DateFormat shortMonthOnly = DateFormat('MMM');
  static final DateFormat fullMonthYear = DateFormat('MMMM yyyy');
  static final DateFormat fullMonthOnly = DateFormat('MMMM');
  static final DateFormat weekdayMonthDayYear = DateFormat('EEE, MMM d, yyyy');
  static final DateFormat fullWeekdayMonthDayYear = DateFormat('EEEE, MMM d, yyyy');

  static String formatCurrency(double amount, String currencyCode) {
    final key = currencyCode.toUpperCase();
    final formatter = _currencyFormatters.putIfAbsent(key, () {
      final symbol = AppPresets.currencySymbol(key);
      final decimals = key == 'JPY' ? 0 : 2;
      return NumberFormat.currency(
        symbol: symbol,
        decimalDigits: decimals,
      );
    });
    return formatter.format(amount);
  }

  static String countdownLabel(int days) {
    if (days <= 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    return 'In $days days';
  }
}
