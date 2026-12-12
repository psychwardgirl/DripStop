import 'package:drip_stop/models/subscription_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SubscriptionModel', () {
    test('round-trips through toMap and fromMap', () {
      final original = SubscriptionModel(
        id: 42,
        name: 'GitHub Copilot',
        category: SubscriptionCategory.cloudDev,
        amount: 10.0,
        currency: 'USD',
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 3, 15),
        reminderDays: 3,
        status: SubscriptionStatus.active,
        colorHex: '#24292F',
        iconKey: 'code',
        notes: 'Individual monthly plan',
      );

      final map = original.toMap();
      final decoded = SubscriptionModel.fromMap(map);

      expect(decoded, equals(original));
      expect(map['billing_cycle'], 'monthly');
      expect(map['reminder_days'], 3);
      expect(map['color_hex'], '#24292F');
      expect(map['icon_key'], 'code');
    });

    test('copyWith updates fields and supports clearing notes and id', () {
      final original = SubscriptionModel(
        id: 7,
        name: 'Netflix',
        category: SubscriptionCategory.entertainment,
        amount: 15.49,
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 10),
        colorHex: '#E50914',
        iconKey: 'movie',
        notes: '4K plan',
      );

      final updated = original.copyWith(
        clearId: true,
        clearNotes: true,
        status: SubscriptionStatus.paused,
        amount: 22.99,
      );

      expect(updated.id, isNull);
      expect(updated.notes, isNull);
      expect(updated.status, SubscriptionStatus.paused);
      expect(updated.amount, 22.99);
      expect(updated.name, 'Netflix');
    });
  });
}
