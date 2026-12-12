import 'package:drip_stop/core/services/export_service.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExportService.generateIcsContent', () {
    test('produces valid RFC 5545 event with RRULE and VALARM for monthly sub', () {
      final sub = SubscriptionModel(
        id: 12,
        name: 'Netflix, Ultra; HD',
        category: SubscriptionCategory.entertainment,
        amount: 22.99,
        currency: 'USD',
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 15),
        reminderDays: 3,
        status: SubscriptionStatus.active,
        colorHex: '#E50914',
        iconKey: 'movie',
        notes: 'Family\nShare',
      );

      final ics = ExportService.generateIcsContent(
        sub,
        now: DateTime(2025, 2, 1),
      );

      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('BEGIN:VEVENT'));
      expect(ics, contains('DTSTART;VALUE=DATE:20250215'));
      expect(ics, contains('DTEND;VALUE=DATE:20250216'));
      expect(ics, contains('RRULE:FREQ=MONTHLY;INTERVAL=1'));
      expect(ics, contains('TRIGGER:-P3D'));
      expect(ics, contains(r'Netflix\, Ultra\; HD'));
      expect(ics, contains(r'Family\nShare'));
      expect(ics, contains('END:VALARM'));
      expect(ics, contains('END:VEVENT'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('omits RRULE for one-shot trial and labels summary Cancel Trial', () {
      final trial = SubscriptionModel(
        id: 3,
        name: 'Adobe CC',
        category: SubscriptionCategory.productivity,
        amount: 59.99,
        currency: 'USD',
        billingCycle: BillingCycle.trial,
        startDate: DateTime(2025, 4, 20),
        reminderDays: 1,
        status: SubscriptionStatus.trial,
        colorHex: '#FA0F00',
        iconKey: 'brush',
      );

      final ics = ExportService.generateIcsContent(
        trial,
        now: DateTime(2025, 4, 18),
      );

      expect(ics, contains('SUMMARY:Cancel Trial: Adobe CC'));
      expect(ics, isNot(contains('RRULE:')));
      expect(ics, contains('TRIGGER:-P1D'));
    });
  });

  group('ExportService JSON backup codec', () {
    test('round-trips subscription list through encodeBackupJson and decodeBackupJson', () {
      final list = [
        SubscriptionModel(
          id: 1,
          name: 'Spotify',
          category: SubscriptionCategory.entertainment,
          amount: 11.99,
          currency: 'USD',
          billingCycle: BillingCycle.monthly,
          startDate: DateTime(2025, 3, 1),
          reminderDays: 3,
          status: SubscriptionStatus.active,
          colorHex: '#1DB954',
          iconKey: 'music',
        ),
        SubscriptionModel(
          id: 2,
          name: '1Password',
          category: SubscriptionCategory.productivity,
          amount: 35.88,
          currency: 'USD',
          billingCycle: BillingCycle.yearly,
          startDate: DateTime(2025, 5, 10),
          reminderDays: 7,
          status: SubscriptionStatus.active,
          colorHex: '#0A6CFF',
          iconKey: 'lock',
          notes: 'Annual vault',
        ),
      ];

      final raw = ExportService.encodeBackupJson(
        list,
        exportedAt: DateTime(2025, 4, 1, 12, 0),
      );
      final restored = ExportService.decodeBackupJson(raw);

      expect(restored.length, 2);
      expect(restored[0].id, isNull); // IDs cleared for fresh DB insertion
      expect(restored[0].name, 'Spotify');
      expect(restored[0].amount, 11.99);
      expect(restored[1].name, '1Password');
      expect(restored[1].notes, 'Annual vault');
    });

    test('supports raw JSON list and rejects malformed backups', () {
      const rawList =
          '[{"name":"ChatGPT Plus","amount":20.0,"category":"Productivity","billing_cycle":"monthly","start_date":"2025-02-01T00:00:00.000","color_hex":"#10A37F","icon_key":"auto_awesome"}]';
      final decoded = ExportService.decodeBackupJson(rawList);
      expect(decoded.single.name, 'ChatGPT Plus');

      expect(
        () => ExportService.decodeBackupJson('   '),
        throwsFormatException,
      );
      expect(
        () => ExportService.decodeBackupJson('{"not_subscriptions": []}'),
        throwsFormatException,
      );
      expect(
        () => ExportService.decodeBackupJson('[{"missing_fields": true}]'),
        throwsFormatException,
      );
    });
  });
}
