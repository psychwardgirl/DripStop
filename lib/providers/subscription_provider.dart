import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/services/database_service.dart';
import 'package:drip_stop/core/services/notification_service.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// User-selected app theme mode (`system`, `light`, or `dark`).
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

enum SubscriptionFilter {
  active,
  all,
  trial,
  paused,
  canceled,
}

class SubscriptionState {
  const SubscriptionState({
    this.items = const [],
    this.isLoading = true,
    this.isDemoActive = false,
    this.hasSeenTutorial = true,
    this.statusFilter = SubscriptionFilter.active,
    this.categoryFilter,
    this.searchQuery = '',
    this.errorMessage,
  });

  final List<SubscriptionModel> items;
  final bool isLoading;
  final bool isDemoActive;
  final bool hasSeenTutorial;
  final SubscriptionFilter statusFilter;
  final String? categoryFilter;
  final String searchQuery;
  final String? errorMessage;

  SubscriptionState copyWith({
    List<SubscriptionModel>? items,
    bool? isLoading,
    bool? isDemoActive,
    bool? hasSeenTutorial,
    SubscriptionFilter? statusFilter,
    String? categoryFilter,
    bool clearCategoryFilter = false,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SubscriptionState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isDemoActive: isDemoActive ?? this.isDemoActive,
      hasSeenTutorial: hasSeenTutorial ?? this.hasSeenTutorial,
      statusFilter: statusFilter ?? this.statusFilter,
      categoryFilter: clearCategoryFilter
          ? null
          : (categoryFilter ?? this.categoryFilter),
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  static const String _metaDemoSeeded = 'demo_seeded';
  static const String _metaDemoActive = 'is_demo_active';
  static const String _metaTutorialSeen = 'tutorial_seen';

  DatabaseService get _db => DatabaseService.instance;
  NotificationService get _notifications => NotificationService.instance;

  @override
  SubscriptionState build() => const SubscriptionState();

  /// Loads subscriptions from SQLite, seeding realistic demo data once on
  /// first launch so the dashboard is immediately useful offline.
  Future<void> loadSubscriptions() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      var items = await _db.getAllSubscriptions();
      final seeded = await _db.getMeta(_metaDemoSeeded);
      var demoActive = (await _db.getMeta(_metaDemoActive)) == 'true';
      final tutorialSeen = (await _db.getMeta(_metaTutorialSeen)) == 'true';

      if (seeded == null && items.isEmpty) {
        final demo = AppPresets.buildDemoSubscriptions();
        items = await _db.insertBatchSubscriptions(demo);
        await _db.setMeta(_metaDemoSeeded, 'true');
        await _db.setMeta(_metaDemoActive, 'true');
        demoActive = true;
      }

      state = state.copyWith(
        items: items,
        isLoading: false,
        isDemoActive: demoActive && items.isNotEmpty,
        hasSeenTutorial: tutorialSeen,
      );

      await _notifications.rescheduleAll(items);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load subscriptions: $e',
      );
    }
  }

  Future<void> markTutorialSeen() async {
    if (!state.hasSeenTutorial) {
      state = state.copyWith(hasSeenTutorial: true);
    }
    await _db.setMeta(_metaTutorialSeen, 'true');
  }

  Future<void> addSubscription(SubscriptionModel sub) async {
    final saved = await _db.insertSubscription(sub);
    state = state.copyWith(
      items: [saved, ...state.items],
      clearError: true,
    );
    await _notifications.scheduleSubscriptionReminder(saved);
  }

  Future<void> updateSubscription(SubscriptionModel sub) async {
    await _db.updateSubscription(sub);
    final updatedList = state.items
        .map((item) => item.id == sub.id ? sub : item)
        .toList();
    state = state.copyWith(items: updatedList, clearError: true);
    await _notifications.scheduleSubscriptionReminder(sub);
  }

  Future<void> deleteSubscription(int id) async {
    await _db.deleteSubscription(id);
    final updatedList = state.items.where((item) => item.id != id).toList();
    state = state.copyWith(
      items: updatedList,
      isDemoActive: updatedList.isNotEmpty && state.isDemoActive,
      clearError: true,
    );
    if (updatedList.isEmpty) {
      await _db.setMeta(_metaDemoActive, 'false');
    }
    await _notifications.cancelReminder(id);
  }

  Future<void> markCanceled(SubscriptionModel sub) async {
    await updateSubscription(
      sub.copyWith(status: SubscriptionStatus.canceled),
    );
  }

  Future<void> togglePauseResume(SubscriptionModel sub) async {
    if (sub.status == SubscriptionStatus.paused ||
        sub.status == SubscriptionStatus.canceled) {
      final restoredStatus = sub.billingCycle == BillingCycle.trial
          ? SubscriptionStatus.trial
          : SubscriptionStatus.active;
      await updateSubscription(sub.copyWith(status: restoredStatus));
    } else {
      await updateSubscription(sub.copyWith(status: SubscriptionStatus.paused));
    }
  }

  Future<void> clearDemoData() async {
    await _db.deleteAllSubscriptions();
    await _db.setMeta(_metaDemoActive, 'false');
    await _notifications.cancelAll();
    state = state.copyWith(
      items: const [],
      isDemoActive: false,
      clearError: true,
    );
  }

  Future<void> loadDemoData() async {
    final demo = AppPresets.buildDemoSubscriptions();
    final inserted = await _db.replaceAllSubscriptions(demo);
    await _db.setMeta(_metaDemoSeeded, 'true');
    await _db.setMeta(_metaDemoActive, 'true');
    state = state.copyWith(
      items: inserted,
      isDemoActive: true,
      clearError: true,
    );
    await _notifications.rescheduleAll(inserted);
  }

  Future<int> importSubscriptions(
    List<SubscriptionModel> incoming, {
    required bool replaceExisting,
  }) async {
    List<SubscriptionModel> updated;
    if (replaceExisting) {
      updated = await _db.replaceAllSubscriptions(incoming);
    } else {
      final added = await _db.insertBatchSubscriptions(incoming);
      updated = [...added, ...state.items];
    }

    await _db.setMeta(_metaDemoActive, 'false');
    state = state.copyWith(
      items: updated,
      isDemoActive: false,
      clearError: true,
    );
    await _notifications.rescheduleAll(updated);
    return incoming.length;
  }

  void setStatusFilter(SubscriptionFilter filter) {
    state = state.copyWith(statusFilter: filter);
  }

  void setCategoryFilter(String? category) {
    if (category == null || category == state.categoryFilter) {
      state = state.copyWith(clearCategoryFilter: true);
    } else {
      state = state.copyWith(categoryFilter: category);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  SubscriptionNotifier.new,
);

final monthlyBurnProvider = Provider<double>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.totalMonthlyBurn(items);
});

final yearlyBurnProvider = Provider<double>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.totalYearlyBurn(items);
});

final dailyBurnProvider = Provider<double>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.dailyEquivalentBurn(items);
});

final inactiveMonthlySavingsProvider = Provider<double>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.monthlySavingsFromInactive(items);
});

final dueIn7DaysProvider = Provider<double>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.amountDueWithinDays(items, days: 7);
});

final dueIn7DaysCountProvider = Provider<int>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.countDueWithinDays(items, days: 7);
});

final primaryCurrencyProvider = Provider<String>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.primaryCurrency(items);
});

final trialDangerListProvider = Provider<List<SubscriptionModel>>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  return BillingCalculator.trialsEndingWithinDays(items, days: 5);
});

final calendarMonthBillsProvider = Provider.family<
    Map<int, List<SubscriptionModel>>, ({int year, int month})>((ref, args) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  final map = <int, List<SubscriptionModel>>{};
  for (final sub in items) {
    if (!sub.isActiveForBurn) continue;
    final dates = BillingCalculator.occurrencesInMonth(
      sub,
      args.year,
      args.month,
    );
    for (final d in dates) {
      map.putIfAbsent(d.day, () => []).add(sub);
    }
  }
  return map;
});

final upcomingSubscriptionsProvider = Provider<List<SubscriptionModel>>((ref) {
  final items = ref.watch(subscriptionProvider.select((s) => s.items));
  final statusFilter =
      ref.watch(subscriptionProvider.select((s) => s.statusFilter));
  final categoryFilter =
      ref.watch(subscriptionProvider.select((s) => s.categoryFilter));
  final query = ref
      .watch(subscriptionProvider.select((s) => s.searchQuery))
      .trim()
      .toLowerCase();

  final filtered = items.where((sub) {
    switch (statusFilter) {
      case SubscriptionFilter.active:
        if (!sub.isActiveForBurn) return false;
      case SubscriptionFilter.trial:
        if (!sub.isTrial) return false;
      case SubscriptionFilter.paused:
        if (sub.status != SubscriptionStatus.paused) return false;
      case SubscriptionFilter.canceled:
        if (sub.status != SubscriptionStatus.canceled) return false;
      case SubscriptionFilter.all:
        break;
    }

    if (categoryFilter != null && sub.category != categoryFilter) {
      return false;
    }

    if (query.isNotEmpty) {
      final matchesName = sub.name.toLowerCase().contains(query);
      final matchesCategory = sub.category.toLowerCase().contains(query);
      final matchesNotes =
          (sub.notes ?? '').toLowerCase().contains(query);
      if (!matchesName && !matchesCategory && !matchesNotes) {
        return false;
      }
    }

    return true;
  }).toList();

  // Pre-compute renewal days once per item instead of inside O(N log N) sort.
  final now = DateTime.now();
  final daysCache = <int, int>{};
  for (var i = 0; i < filtered.length; i++) {
    final sub = filtered[i];
    daysCache[identityHashCode(sub)] =
        BillingCalculator.daysUntilRenewal(sub, now: now);
  }

  filtered.sort((a, b) {
    if (a.isActiveForBurn != b.isActiveForBurn) {
      return a.isActiveForBurn ? -1 : 1;
    }
    final daysA = daysCache[identityHashCode(a)] ?? 0;
    final daysB = daysCache[identityHashCode(b)] ?? 0;
    final cmp = daysA.compareTo(daysB);
    if (cmp != 0) return cmp;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

  return filtered;
});
