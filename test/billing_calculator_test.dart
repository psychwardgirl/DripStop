import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:flutter_test/flutter_test.dart';

SubscriptionModel _makeSub({
  int? id = 1,
  String name = 'Test Service',
  String category = SubscriptionCategory.entertainment,
  double amount = 10.0,
  String billingCycle = BillingCycle.monthly,
  required DateTime startDate,
  String status = SubscriptionStatus.active,
}) {
  return SubscriptionModel(
    id: id,
    name: name,
    category: category,
    amount: amount,
    billingCycle: billingCycle,
    startDate: startDate,
    status: status,
    colorHex: '#4F46E5',
    iconKey: 'subscriptions',
  );
}

void main() {
  group('BillingCalculator.nextRenewalDate', () {
    test('handles Jan 31 rolling to Feb 28 in non-leap year', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 31),
      );
      final next = BillingCalculator.nextRenewalDate(
        sub,
        now: DateTime(2025, 2, 1),
      );
      expect(next, DateTime(2025, 2, 28));
    });

    test('handles Jan 31 rolling to Feb 29 in leap year and back to Mar 31', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2024, 1, 31),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2024, 2, 10)),
        DateTime(2024, 2, 29),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2024, 3, 1)),
        DateTime(2024, 3, 31),
      );
    });

    test('handles Feb 29 yearly subscription across non-leap and leap years', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.yearly,
        startDate: DateTime(2024, 2, 29),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2025, 1, 15)),
        DateTime(2025, 2, 28),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2028, 1, 15)),
        DateTime(2028, 2, 29),
      );
    });

    test('handles quarterly month-end clamping', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.quarterly,
        startDate: DateTime(2025, 1, 31),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2025, 2, 1)),
        DateTime(2025, 4, 30),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2025, 5, 1)),
        DateTime(2025, 7, 31),
      );
    });

    test('returns today when renewal lands on current day', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.weekly,
        startDate: DateTime(2025, 3, 1),
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2025, 3, 15)),
        DateTime(2025, 3, 15),
      );
      expect(
        BillingCalculator.daysUntilRenewal(sub, now: DateTime(2025, 3, 15)),
        0,
      );
    });

    test('returns future startDate directly without rolling back', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.trial,
        startDate: DateTime(2025, 5, 20),
        status: SubscriptionStatus.trial,
      );
      expect(
        BillingCalculator.nextRenewalDate(sub, now: DateTime(2025, 5, 16)),
        DateTime(2025, 5, 20),
      );
      expect(
        BillingCalculator.daysUntilRenewal(sub, now: DateTime(2025, 5, 16)),
        4,
      );
    });
  });

  group('BillingCalculator.occurrencesInMonth', () {
    test('returns multiple weekly occurrences in a month', () {
      final sub = _makeSub(
        billingCycle: BillingCycle.weekly,
        startDate: DateTime(2025, 3, 1),
      );
      final occurrences = BillingCalculator.occurrencesInMonth(sub, 2025, 3);
      expect(occurrences, [
        DateTime(2025, 3, 1),
        DateTime(2025, 3, 8),
        DateTime(2025, 3, 15),
        DateTime(2025, 3, 22),
        DateTime(2025, 3, 29),
      ]);
    });

    test('excludes paused/canceled by default', () {
      final paused = _makeSub(
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 10),
        status: SubscriptionStatus.paused,
      );
      expect(BillingCalculator.occurrencesInMonth(paused, 2025, 3), isEmpty);
      expect(
        BillingCalculator.occurrencesInMonth(
          paused,
          2025,
          3,
          includeInactive: true,
        ),
        [DateTime(2025, 3, 10)],
      );
    });
  });

  group('BillingCalculator burn-rate math', () {
    test('normalizes weekly, monthly, trial, quarterly, and yearly accurately', () {
      final weekly = _makeSub(
        amount: 10.0,
        billingCycle: BillingCycle.weekly,
        startDate: DateTime(2025, 1, 1),
      );
      final monthly = _makeSub(
        amount: 15.0,
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 1),
      );
      final trial = _makeSub(
        amount: 20.0,
        billingCycle: BillingCycle.trial,
        startDate: DateTime(2025, 1, 5),
        status: SubscriptionStatus.trial,
      );
      final quarterly = _makeSub(
        amount: 30.0,
        billingCycle: BillingCycle.quarterly,
        startDate: DateTime(2025, 1, 1),
      );
      final yearly = _makeSub(
        amount: 120.0,
        billingCycle: BillingCycle.yearly,
        startDate: DateTime(2025, 1, 1),
      );

      expect(BillingCalculator.monthlyEquivalent(weekly), closeTo(43.33, 0.001));
      expect(BillingCalculator.yearlyEquivalent(weekly), closeTo(520.0, 0.001));

      expect(BillingCalculator.monthlyEquivalent(monthly), closeTo(15.0, 0.001));
      expect(BillingCalculator.yearlyEquivalent(monthly), closeTo(180.0, 0.001));

      expect(BillingCalculator.monthlyEquivalent(trial), closeTo(20.0, 0.001));
      expect(BillingCalculator.yearlyEquivalent(trial), closeTo(240.0, 0.001));

      expect(BillingCalculator.monthlyEquivalent(quarterly), closeTo(10.0, 0.001));
      expect(BillingCalculator.yearlyEquivalent(quarterly), closeTo(120.0, 0.001));

      expect(BillingCalculator.monthlyEquivalent(yearly), closeTo(10.0, 0.001));
      expect(BillingCalculator.yearlyEquivalent(yearly), closeTo(120.0, 0.001));
    });

    test('excludes paused and canceled subscriptions from totals', () {
      final list = [
        _makeSub(
          id: 1,
          amount: 20.0,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.active,
        ),
        _makeSub(
          id: 2,
          amount: 50.0,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.paused,
        ),
        _makeSub(
          id: 3,
          amount: 99.0,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.canceled,
        ),
      ];

      expect(BillingCalculator.totalMonthlyBurn(list), closeTo(20.0, 0.001));
      expect(BillingCalculator.totalYearlyBurn(list), closeTo(240.0, 0.001));
    });

    test('computes due within 7 days, trials within 5 days, and annualized trial risk', () {
      final now = DateTime(2025, 6, 10);
      final list = [
        _makeSub(
          id: 1,
          name: 'Trial Soon',
          amount: 20.0,
          billingCycle: BillingCycle.trial,
          startDate: DateTime(2025, 6, 12), // 2 days
          status: SubscriptionStatus.trial,
        ),
        _makeSub(
          id: 2,
          name: 'Trial Edge',
          amount: 10.0,
          billingCycle: BillingCycle.trial,
          startDate: DateTime(2025, 6, 15), // 5 days
          status: SubscriptionStatus.trial,
        ),
        _makeSub(
          id: 3,
          name: 'Trial Later',
          amount: 15.0,
          billingCycle: BillingCycle.trial,
          startDate: DateTime(2025, 6, 17), // 7 days (outside 5-day danger zone, inside 7 days)
          status: SubscriptionStatus.trial,
        ),
        _makeSub(
          id: 4,
          name: 'Far Monthly',
          amount: 50.0,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 6, 25), // 15 days
          status: SubscriptionStatus.active,
        ),
      ];

      expect(
        BillingCalculator.amountDueWithinDays(list, days: 7, now: now),
        closeTo(45.0, 0.001),
      );
      expect(
        BillingCalculator.countDueWithinDays(list, days: 7, now: now),
        3,
      );

      final dangerTrials =
          BillingCalculator.trialsEndingWithinDays(list, days: 5, now: now);
      expect(dangerTrials.map((e) => e.name).toList(), ['Trial Soon', 'Trial Edge']);

      expect(
        BillingCalculator.annualizedTrialRisk(list),
        closeTo((20.0 + 10.0 + 15.0) * 12.0, 0.001),
      );
    });

    test('computes dailyEquivalentBurn, monthlySavingsFromInactive, and cached formatCurrency', () {
      final list = [
        _makeSub(
          id: 1,
          amount: 30.4375,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.active,
        ),
        _makeSub(
          id: 2,
          amount: 24.0,
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.paused,
        ),
        _makeSub(
          id: 3,
          amount: 120.0,
          billingCycle: BillingCycle.yearly,
          startDate: DateTime(2025, 1, 1),
          status: SubscriptionStatus.canceled,
        ),
      ];

      expect(BillingCalculator.dailyEquivalentBurn(list), closeTo(1.0, 0.001));
      expect(
        BillingCalculator.monthlySavingsFromInactive(list),
        closeTo(34.0, 0.001),
      );
      expect(BillingCalculator.formatCurrency(15.49, 'USD'), r'$15.49');
      expect(BillingCalculator.formatCurrency(1200, 'JPY'), '¥1,200');
    });
  });
}
