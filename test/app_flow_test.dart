import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/services/export_service.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/providers/subscription_provider.dart';
import 'package:drip_stop/screens/add_edit_sheet.dart';
import 'package:drip_stop/screens/analytics_screen.dart';
import 'package:drip_stop/screens/calendar_screen.dart';
import 'package:drip_stop/screens/home_screen.dart';
import 'package:drip_stop/widgets/subscription_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory SubscriptionNotifier for deterministic end-to-end UI flow tests
/// without touching Android SQLite or NotificationManager channels.
class FakeSubscriptionNotifier extends SubscriptionNotifier {
  FakeSubscriptionNotifier(this._initialItems, {bool demoActive = true})
      : _initialDemoActive = demoActive;

  final List<SubscriptionModel> _initialItems;
  final bool _initialDemoActive;
  int _nextId = 1000;

  @override
  SubscriptionState build() {
    return SubscriptionState(
      items: List<SubscriptionModel>.from(_initialItems),
      isLoading: false,
      isDemoActive: _initialDemoActive,
      hasSeenTutorial: true,
    );
  }

  @override
  Future<void> loadSubscriptions() async {
    state = state.copyWith(isLoading: false, clearError: true);
  }

  @override
  Future<void> addSubscription(SubscriptionModel sub) async {
    final saved = sub.copyWith(id: _nextId++);
    state = state.copyWith(
      items: [saved, ...state.items],
      clearError: true,
    );
  }

  @override
  Future<void> updateSubscription(SubscriptionModel sub) async {
    state = state.copyWith(
      items: state.items.map((item) => item.id == sub.id ? sub : item).toList(),
      clearError: true,
    );
  }

  @override
  Future<void> deleteSubscription(int id) async {
    final updated = state.items.where((item) => item.id != id).toList();
    state = state.copyWith(
      items: updated,
      isDemoActive: updated.isNotEmpty && state.isDemoActive,
      clearError: true,
    );
  }

  @override
  Future<void> clearDemoData() async {
    state = state.copyWith(
      items: const [],
      isDemoActive: false,
      clearError: true,
    );
  }

  @override
  Future<void> loadDemoData() async {
    final demo = _seededDemoItems();
    state = state.copyWith(
      items: demo,
      isDemoActive: true,
      clearError: true,
    );
  }

  @override
  Future<int> importSubscriptions(
    List<SubscriptionModel> incoming, {
    required bool replaceExisting,
  }) async {
    final withIds =
        incoming.map((s) => s.copyWith(id: _nextId++)).toList();
    state = state.copyWith(
      items: replaceExisting ? withIds : [...withIds, ...state.items],
      isDemoActive: false,
      clearError: true,
    );
    return incoming.length;
  }

  @override
  Future<void> markTutorialSeen() async {
    state = state.copyWith(hasSeenTutorial: true);
  }
}

List<SubscriptionModel> _seededDemoItems() {
  final raw = AppPresets.buildDemoSubscriptions();
  return List.generate(
    raw.length,
    (index) => raw[index].copyWith(id: index + 1),
  );
}

Widget _wrapScreen(
  Widget child, {
  required FakeSubscriptionNotifier Function() createNotifier,
}) {
  return ProviderScope(
    overrides: [
      subscriptionProvider.overrideWith(createNotifier),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final mode = ref.watch(themeModeProvider);
        return MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: child,
        );
      },
    ),
  );
}

void main() {
  void configurePhoneViewport(WidgetTester tester) {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('HomeScreen full dashboard, filters, search, trial cancel, demo reset & theme toggle', (
    WidgetTester tester,
  ) async {
    configurePhoneViewport(tester);
    final demo = _seededDemoItems();

    await tester.pumpWidget(
      _wrapScreen(
        const HomeScreen(),
        createNotifier: () => FakeSubscriptionNotifier(demo, demoActive: true),
      ),
    );
    await tester.pumpAndSettle();

    // Hero card + demo banner + 2 urgent trials in Trial Danger Zone
    expect(find.text('Monthly Burn Rate'), findsOneWidget);
    expect(find.text('Trial Danger Zone (2)'), findsOneWidget);
    expect(find.text('Sample demo data loaded offline.'), findsOneWidget);
    expect(find.text('Adobe CC'), findsWidgets);
    expect(find.text('Claude Pro'), findsWidgets);

    // Cancel first trial directly from Trial Danger Zone
    await tester.tap(find.text('Mark Canceled').first);
    await tester.pumpAndSettle();
    expect(find.text('Trial Danger Zone (1)'), findsOneWidget);

    // Filter chips: Trials -> Paused -> Canceled -> Active
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Trials'));
    await tester.tap(find.widgetWithText(FilterChip, 'Trials'));
    await tester.pumpAndSettle();
    expect(find.text('Claude Pro'), findsWidgets);

    final pausedChip = find.widgetWithText(FilterChip, 'Paused');
    await tester.ensureVisible(pausedChip);
    await tester.tap(pausedChip);
    await tester.pumpAndSettle();
    expect(find.text('Peloton'), findsOneWidget);

    final canceledChip = find.widgetWithText(FilterChip, 'Canceled');
    await tester.ensureVisible(canceledChip);
    await tester.tap(canceledChip);
    await tester.pumpAndSettle();
    expect(find.text('Adobe CC'), findsOneWidget);

    final activeChip = find.widgetWithText(FilterChip, 'Active');
    await tester.ensureVisible(activeChip);
    await tester.tap(activeChip);
    await tester.pumpAndSettle();

    // Search toggle & filtering for Spotify
    await tester.tap(find.byTooltip('Search subscriptions'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Spotify');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SubscriptionTile),
        matching: find.text('Spotify'),
      ),
      findsOneWidget,
    );
    expect(find.text('Google One'), findsNothing);

    // Clear search & close search bar
    await tester.tap(find.byTooltip('Search subscriptions'));
    await tester.pumpAndSettle();

    // Clear Demo Data -> empty state -> Load Demo Data
    await tester.tap(find.text('Clear Demo Data'));
    await tester.pumpAndSettle();
    expect(find.text('No subscriptions tracked yet'), findsOneWidget);

    await tester.ensureVisible(find.text('Load Demo Data'));
    await tester.tap(find.text('Load Demo Data'));
    await tester.pumpAndSettle();
    expect(find.text('Trial Danger Zone (2)'), findsOneWidget);

    // Cycle theme mode: system -> light -> dark -> system
    await tester.tap(find.byTooltip('Theme: system'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Theme: light'), findsOneWidget);

    await tester.tap(find.byTooltip('Theme: light'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Theme: dark'), findsOneWidget);

    await tester.tap(find.byTooltip('Theme: dark'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Theme: system'), findsOneWidget);
  });

  testWidgets('AddEditSheet creates subscription via preset and edits amount', (
    WidgetTester tester,
  ) async {
    configurePhoneViewport(tester);

    await tester.pumpWidget(
      _wrapScreen(
        Scaffold(
          body: const HomeScreen(),
          floatingActionButton: Builder(
            builder: (context) => FloatingActionButton(
              onPressed: () => AddEditSheet.show(context),
              child: const Icon(Icons.add),
            ),
          ),
        ),
        createNotifier: () => FakeSubscriptionNotifier(const [], demoActive: false),
      ),
    );
    await tester.pumpAndSettle();

    // Open AddEditSheet
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Quick-Pick Presets'), findsOneWidget);

    // Search presets for Netflix and tap the preset card (.last, since .first is EditableText)
    await tester.enterText(
      find.widgetWithText(TextField, 'Filter presets (Netflix, iCloud, Gym...)'),
      'Netflix',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Netflix').last);
    await tester.pumpAndSettle();

    // Burn Impact Preview should reflect $15.49/mo • $185.88/yr
    expect(find.text('Burn Impact Preview'), findsOneWidget);
    expect(find.textContaining(r'$15.49/mo • $185.88/yr'), findsOneWidget);

    // Save new subscription (Add Subscription appears in header + button)
    final addBtn = find.text('Add Subscription').last;
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text(r'$15.49'), findsWidgets);

    // Tap Netflix tile to edit its amount to 22.99
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Subscription'), findsOneWidget);

    final amountField = find.widgetWithText(TextFormField, '15.49');
    await tester.enterText(amountField, '22.99');
    await tester.pumpAndSettle();

    final saveBtn = find.text('Save Changes');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text(r'$22.99'), findsWidgets);
  });

  testWidgets('CalendarScreen month navigation, Day-Detail sheet, and quick-add', (
    WidgetTester tester,
  ) async {
    configurePhoneViewport(tester);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final dueToday = SubscriptionModel(
      id: 1,
      name: 'Cloud Backup',
      category: SubscriptionCategory.cloudDev,
      amount: 9.99,
      currency: 'USD',
      billingCycle: BillingCycle.monthly,
      startDate: today,
      colorHex: '#007AFF',
      iconKey: 'cloud',
    );

    await tester.pumpWidget(
      _wrapScreen(
        const CalendarScreen(),
        createNotifier: () =>
            FakeSubscriptionNotifier([dueToday], demoActive: false),
      ),
    );
    await tester.pumpAndSettle();

    final currentMonthTitle = BillingCalculator.fullMonthYear.format(
      DateTime(today.year, today.month, 1),
    );
    expect(find.text(currentMonthTitle), findsOneWidget);

    // Navigate forward one month and back to Today
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    final nextMonthTitle = BillingCalculator.fullMonthYear.format(
      DateTime(today.year, today.month + 1, 1),
    );
    expect(find.text(nextMonthTitle), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text(currentMonthTitle), findsOneWidget);

    // Tap today's cell inside the GridView to open Day-Detail sheet
    final dayInGrid = find.descendant(
      of: find.byType(GridView),
      matching: find.text('${today.day}'),
    );
    await tester.tap(dayInGrid);
    await tester.pumpAndSettle();

    expect(find.text('1 bill due'), findsOneWidget);
    expect(find.text('Cloud Backup'), findsWidgets);

    final quickAddLabel =
        'Add bill on ${BillingCalculator.shortMonthDay.format(today)}';
    expect(find.text(quickAddLabel), findsOneWidget);

    await tester.tap(find.text(quickAddLabel));
    await tester.pumpAndSettle();
    expect(find.text('Quick-Pick Presets'), findsOneWidget);
    expect(find.text('Add Subscription'), findsWidgets);
  });

  testWidgets('AnalyticsScreen chart toggle, insights, JSON import & tutorial replay', (
    WidgetTester tester,
  ) async {
    configurePhoneViewport(tester);
    final demo = _seededDemoItems();

    await tester.pumpWidget(
      _wrapScreen(
        const AnalyticsScreen(),
        createNotifier: () => FakeSubscriptionNotifier(demo, demoActive: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monthly Category Breakdown'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Paused & Canceled Savings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Most Expensive Subscription'), findsOneWidget);
    expect(find.text('Avg Monthly Spend'), findsOneWidget);
    expect(find.text('Annualized Trial Risk'), findsOneWidget);
    expect(find.text('Paused & Canceled Savings'), findsOneWidget);

    // Scroll back up to toggle Monthly -> Annualized
    await tester.scrollUntilVisible(
      find.text('Annualized'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Annualized'));
    await tester.pumpAndSettle();
    expect(find.text('Annualized Category Breakdown'), findsOneWidget);

    // Scroll to Import JSON Backup button and test validation + valid import
    final importBtn = find.text('Import JSON Backup');
    await tester.scrollUntilVisible(
      importBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(importBtn);
    await tester.pumpAndSettle();

    expect(find.text('Import JSON Backup'), findsWidgets);

    // Submit invalid JSON first -> expects validation error message
    final jsonField = find.byType(TextField).last;
    await tester.enterText(jsonField, '{bad json');
    await tester.tap(find.text('Import JSON'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unexpected'), findsOneWidget);

    // Submit valid ExportService backup JSON
    final validBackup = ExportService.encodeBackupJson([
      SubscriptionModel(
        name: 'Proton Pass',
        category: SubscriptionCategory.productivity,
        amount: 4.99,
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(2025, 1, 1),
        colorHex: '#4F46E5',
        iconKey: 'lock',
      ),
    ]);
    await tester.enterText(jsonField, validBackup);
    await tester.tap(find.text('Import JSON'));
    await tester.pumpAndSettle();

    expect(find.text('Imported 1 subscription.'), findsOneWidget);

    // Replay Interactive Tutorial
    final replayBtn = find.text('Replay Interactive Tutorial');
    await tester.scrollUntilVisible(
      replayBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(replayBtn);
    await tester.pumpAndSettle();
    expect(find.text('Stop Recurring Leaks'), findsOneWidget);
  });
}
