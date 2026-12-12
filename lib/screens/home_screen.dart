import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drip_stop/core/services/export_service.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/providers/subscription_provider.dart';
import 'package:drip_stop/screens/add_edit_sheet.dart';
import 'package:drip_stop/screens/tutorial_screen.dart';
import 'package:drip_stop/widgets/burn_rate_hero_card.dart';
import 'package:drip_stop/widgets/subscription_tile.dart';
import 'package:drip_stop/widgets/trial_warning_banner.dart';

/// Main dashboard showing branded DripStop header, Burn-Rate Hero Card,
/// Free Trial Warning Strip, status filters, and lazy-rendered Upcoming Renewals.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleExportIcs(SubscriptionModel sub) async {
    try {
      await ExportService.exportSubscriptionIcs(sub);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export .ics: $e')),
      );
    }
  }

  Future<void> _confirmDelete(SubscriptionModel sub) async {
    if (sub.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete subscription?'),
        content: Text('Delete "${sub.name}" permanently from this device?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(subscriptionProvider.notifier)
          .deleteSubscription(sub.id!);
    }
  }

  void _cycleThemeMode(ThemeMode current) {
    HapticFeedback.selectionClick();
    final next = switch (current) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    ref.read(themeModeProvider.notifier).state = next;
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(subscriptionProvider.select((s) => s.isLoading));
    final isDemoActive =
        ref.watch(subscriptionProvider.select((s) => s.isDemoActive));
    final statusFilter =
        ref.watch(subscriptionProvider.select((s) => s.statusFilter));
    final items = ref.watch(subscriptionProvider.select((s) => s.items));

    final monthlyBurn = ref.watch(monthlyBurnProvider);
    final yearlyBurn = ref.watch(yearlyBurnProvider);
    final dailyBurn = ref.watch(dailyBurnProvider);
    final dueIn7Days = ref.watch(dueIn7DaysProvider);
    final dueIn7DaysCount = ref.watch(dueIn7DaysCountProvider);
    final primaryCurrency = ref.watch(primaryCurrencyProvider);
    final dangerTrials = ref.watch(trialDangerListProvider);
    final upcoming = ref.watch(upcomingSubscriptionsProvider);
    final themeMode = ref.watch(themeModeProvider);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeCount = items.where((s) => s.isActiveForBurn).length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text('DripStop'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'How to Use DripStop',
            onPressed: () {
              HapticFeedback.selectionClick();
              TutorialScreen.show(context);
            },
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'Search subscriptions',
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  ref.read(subscriptionProvider.notifier).setSearchQuery('');
                }
              });
            },
            icon: Icon(
              _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Theme: ${themeMode.name}',
            onPressed: () => _cycleThemeMode(themeMode),
            icon: Icon(
              switch (themeMode) {
                ThemeMode.light => Icons.light_mode_rounded,
                ThemeMode.dark => Icons.dark_mode_rounded,
                ThemeMode.system => Icons.brightness_auto_rounded,
              },
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(subscriptionProvider.notifier).loadSubscriptions(),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    sliver: SliverList.list(
                      children: [
                        if (_showSearch) ...[
                          TextField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(subscriptionProvider.notifier)
                                .setSearchQuery(value),
                            decoration: InputDecoration(
                              hintText: 'Search by name, category, or notes...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(subscriptionProvider.notifier)
                                            .setSearchQuery('');
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (isDemoActive) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer
                                  .withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 18,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Sample demo data loaded offline.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => ref
                                      .read(subscriptionProvider.notifier)
                                      .clearDemoData(),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Clear Demo Data'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        BurnRateHeroCard(
                          monthlyBurn: monthlyBurn,
                          yearlyBurn: yearlyBurn,
                          dailyBurn: dailyBurn,
                          dueIn7Days: dueIn7Days,
                          dueIn7DaysCount: dueIn7DaysCount,
                          currencyCode: primaryCurrency,
                          activeCount: activeCount,
                        ),
                        if (dangerTrials.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          TrialWarningBanner(
                            expiringTrials: dangerTrials,
                            onExportIcs: _handleExportIcs,
                            onMarkCanceled: (trial) => ref
                                .read(subscriptionProvider.notifier)
                                .markCanceled(trial),
                            onTapTrial: (trial) =>
                                AddEditSheet.show(context, existing: trial),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Text(
                              'Upcoming Renewals',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${upcoming.length} ${upcoming.length == 1 ? 'item' : 'items'}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final filter
                                  in SubscriptionFilter.values) ...[
                                FilterChip(
                                  label: Text(_filterLabel(filter)),
                                  selected: statusFilter == filter,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(subscriptionProvider.notifier)
                                        .setStatusFilter(filter);
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                  if (upcoming.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverToBoxAdapter(
                        child: _EmptySubscriptionsCard(
                          hasAnyItems: items.isNotEmpty,
                          onAddTap: () => AddEditSheet.show(context),
                          onLoadDemoTap: () => ref
                              .read(subscriptionProvider.notifier)
                              .loadDemoData(),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverList.builder(
                        itemCount: upcoming.length,
                        itemBuilder: (context, index) {
                          final sub = upcoming[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey('anim_${sub.id ?? sub.name}'),
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(
                                milliseconds: 180 + (index.clamp(0, 6) * 30),
                              ),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, (1 - value) * 8),
                                    child: child,
                                  ),
                                );
                              },
                              child: SubscriptionTile(
                                subscription: sub,
                                onTap: () =>
                                    AddEditSheet.show(context, existing: sub),
                                onTogglePause: () => ref
                                    .read(subscriptionProvider.notifier)
                                    .togglePauseResume(sub),
                                onExportIcs: () => _handleExportIcs(sub),
                                onMarkCanceled: () => ref
                                    .read(subscriptionProvider.notifier)
                                    .markCanceled(sub),
                                onDelete: () => _confirmDelete(sub),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  String _filterLabel(SubscriptionFilter filter) {
    switch (filter) {
      case SubscriptionFilter.active:
        return 'Active';
      case SubscriptionFilter.all:
        return 'All';
      case SubscriptionFilter.trial:
        return 'Trials';
      case SubscriptionFilter.paused:
        return 'Paused';
      case SubscriptionFilter.canceled:
        return 'Canceled';
    }
  }
}

class _EmptySubscriptionsCard extends StatelessWidget {
  const _EmptySubscriptionsCard({
    required this.hasAnyItems,
    required this.onAddTap,
    required this.onLoadDemoTap,
  });

  final bool hasAnyItems;
  final VoidCallback onAddTap;
  final VoidCallback onLoadDemoTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          children: [
            Icon(
              hasAnyItems
                  ? Icons.filter_alt_off_rounded
                  : Icons.subscriptions_outlined,
              size: 44,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              hasAnyItems
                  ? 'No subscriptions match this filter'
                  : 'No subscriptions tracked yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyItems
                  ? 'Try switching filters or clearing your search query.'
                  : 'Tap + to pick from 29 built-in services or add a custom recurring bill.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Subscription'),
                ),
                if (!hasAnyItems)
                  OutlinedButton.icon(
                    onPressed: onLoadDemoTap,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Load Demo Data'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
