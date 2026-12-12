import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/screens/tutorial_screen.dart';
import 'package:drip_stop/widgets/burn_rate_hero_card.dart';
import 'package:drip_stop/widgets/subscription_tile.dart';
import 'package:drip_stop/widgets/trial_warning_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppPresets includes at least 25 built-in service templates', () {
    expect(AppPresets.services.length, greaterThanOrEqualTo(25));
  });

  testWidgets('Core dashboard widgets render cleanly in Light and Dark themes', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final trial = SubscriptionModel(
      id: 1,
      name: 'Adobe CC',
      category: SubscriptionCategory.productivity,
      amount: 59.99,
      currency: 'USD',
      billingCycle: BillingCycle.trial,
      startDate: today.add(const Duration(days: 2)),
      reminderDays: 1,
      status: SubscriptionStatus.trial,
      colorHex: '#FA0F00',
      iconKey: 'brush',
    );

    final spotify = SubscriptionModel(
      id: 2,
      name: 'Spotify',
      category: SubscriptionCategory.entertainment,
      amount: 11.99,
      currency: 'USD',
      billingCycle: BillingCycle.monthly,
      startDate: today.add(const Duration(days: 1)),
      reminderDays: 3,
      status: SubscriptionStatus.active,
      colorHex: '#1DB954',
      iconKey: 'music',
    );

    Widget buildHarness(ThemeData theme) {
      return MaterialApp(
        theme: theme,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const BurnRateHeroCard(
                monthlyBurn: 71.98,
                yearlyBurn: 863.76,
                dailyBurn: 2.36,
                dueIn7Days: 71.98,
                dueIn7DaysCount: 2,
                currencyCode: 'USD',
                activeCount: 2,
              ),
              const SizedBox(height: 12),
              TrialWarningBanner(
                expiringTrials: [trial],
                onExportIcs: (_) {},
                onMarkCanceled: (_) {},
              ),
              const SizedBox(height: 12),
              SubscriptionTile(
                subscription: spotify,
                onTap: () {},
                onTogglePause: () {},
                onExportIcs: () {},
                onMarkCanceled: () {},
                onDelete: () {},
              ),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(buildHarness(AppTheme.lightTheme));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Burn Rate'), findsOneWidget);
    expect(find.text('Trial Danger Zone (1)'), findsOneWidget);
    expect(find.text('Adobe CC'), findsOneWidget);
    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);

    await tester.pumpWidget(buildHarness(AppTheme.darkTheme));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Burn Rate'), findsOneWidget);
    expect(find.text('Projected Annual'), findsOneWidget);
  });

  testWidgets('TutorialScreen navigates through all 5 pages and finishes', (
    WidgetTester tester,
  ) async {
    var popped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  await TutorialScreen.show(context);
                  popped = true;
                },
                child: const Text('Open Guide'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Guide'));
    await tester.pumpAndSettle();

    expect(find.text('Stop Recurring Leaks'), findsOneWidget);
    expect(find.text('Quick Guide • 1/5'), findsOneWidget);

    for (var step = 0; step < 4; step++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Insights & JSON Backups'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(popped, isTrue);
  });
}
