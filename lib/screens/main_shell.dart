import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drip_stop/core/services/notification_service.dart';
import 'package:drip_stop/providers/subscription_provider.dart';
import 'package:drip_stop/screens/add_edit_sheet.dart';
import 'package:drip_stop/screens/analytics_screen.dart';
import 'package:drip_stop/screens/calendar_screen.dart';
import 'package:drip_stop/screens/home_screen.dart';
import 'package:drip_stop/screens/tutorial_screen.dart';

/// Root Material 3 navigation shell hosting Home, Calendar, and Analytics,
/// deferred startup initialization, and first-launch onboarding tutorial.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;
  bool _tutorialTriggered = false;

  static const List<Widget> _screens = [
    HomeScreen(),
    CalendarScreen(),
    AnalyticsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await NotificationService.instance.initialize();
      await NotificationService.instance.requestPermissions();
      await ref.read(subscriptionProvider.notifier).loadSubscriptions();

      if (!mounted || _tutorialTriggered) return;
      final state = ref.read(subscriptionProvider);
      if (!state.hasSeenTutorial) {
        _tutorialTriggered = true;
        await ref.read(subscriptionProvider.notifier).markTutorialSeen();
        if (mounted) {
          await TutorialScreen.show(context);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.selectionClick();
          AddEditSheet.show(context);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }
}
