import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drip_stop/core/constants/app_theme.dart';

/// Interactive 5-page onboarding & help guide explaining DripStop's features
/// with tactile visual previews and zero-cloud privacy highlights.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const TutorialScreen(),
      ),
    );
  }

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const int _totalPages = 5;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextOrFinish() {
    HapticFeedback.selectionClick();
    if (_pageIndex < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previous() {
    HapticFeedback.selectionClick();
    if (_pageIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLast = _pageIndex == _totalPages - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Quick Guide • ${_pageIndex + 1}/$_totalPages',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop();
                    },
                    child: Text(isLast ? 'Close' : 'Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                children: const [
                  _TutorialPage(
                    title: 'Stop Recurring Leaks',
                    subtitle:
                        'Track every subscription, recurring bill, and free trial 100% offline on your device — zero accounts, zero cloud sync, zero tracking.',
                    bullets: [
                      'Monthly & Projected Annual Burn Rate at a glance',
                      'See upcoming bills due in the next 7 days',
                      'All data stored locally in encrypted device storage',
                    ],
                    preview: _WelcomePreview(),
                  ),
                  _TutorialPage(
                    title: 'Add Bills in Seconds',
                    subtitle:
                        'Tap the + Add button to pick from 29 built-in service templates or customize any recurring schedule.',
                    bullets: [
                      'Supports Weekly, Monthly, Quarterly, Yearly & Trials',
                      'Live monthly/yearly impact preview before saving',
                      'Smart month-end handling (e.g. Jan 31 → Feb 28/29)',
                    ],
                    preview: _PresetsPreview(),
                  ),
                  _TutorialPage(
                    title: 'Catch Free Trials Early',
                    subtitle:
                        'Any free trial expiring within 5 days rises straight into the Trial Danger Zone banner at the top of Home.',
                    bullets: [
                      '9:00 AM local Android alerts 1, 3, or 7 days before renewal',
                      'Export an .ics reminder straight into your calendar app',
                      'One-tap Mark Canceled stops burn rate & cancels alarms',
                    ],
                    preview: _TrialDangerPreview(),
                  ),
                  _TutorialPage(
                    title: 'Calendar & Quick Gestures',
                    subtitle:
                        'Visualize renewal clusters across the month and manage subscriptions effortlessly with swipe gestures.',
                    bullets: [
                      'Tap any calendar date to view due bills & add a bill on that day',
                      'Swipe right on a bill to Pause or Resume anytime',
                      'Swipe left to Delete, or tap to edit details',
                    ],
                    preview: _CalendarGesturePreview(),
                  ),
                  _TutorialPage(
                    title: 'Insights & JSON Backups',
                    subtitle:
                        'Inspect category spend shares on the Analytics tab and back up your data locally whenever you switch phones.',
                    bullets: [
                      'Interactive Donut Chart with Monthly vs Annualized toggle',
                      'Track Paused & Canceled Savings plus Annualized Trial Risk',
                      'Export & Import portable JSON backups via Android Share',
                    ],
                    preview: _AnalyticsBackupPreview(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (index) {
                      final active = index == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: active ? 24 : 8,
                        decoration: BoxDecoration(
                          color: active
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (_pageIndex > 0) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _previous,
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: const Text('Back'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: _nextOrFinish,
                          icon: Icon(
                            isLast
                                ? Icons.check_circle_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isLast ? 'Get Started' : 'Next',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialPage extends StatelessWidget {
  const _TutorialPage({
    required this.title,
    required this.subtitle,
    required this.bullets,
    required this.preview,
  });

  final String title;
  final String subtitle;
  final List<String> bullets;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: preview),
          const SizedBox(height: 24),
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          for (final item in bullets) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppTheme.successTeal.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: AppTheme.successTeal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WelcomePreview extends StatelessWidget {
  const _WelcomePreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppTheme.heroGradientLight,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 80,
              height: 80,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'DripStop',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '100% Offline • SQLite Privacy',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetsPreview extends StatelessWidget {
  const _PresetsPreview();

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Netflix', Icons.movie_rounded, const Color(0xFFE50914), '\$15.49'),
      ('Spotify', Icons.music_note_rounded, const Color(0xFF1DB954), '\$11.99'),
      (
        'ChatGPT',
        Icons.auto_awesome_rounded,
        const Color(0xFF10A37F),
        '\$20.00'
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final item in items)
              Container(
                width: 86,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                decoration: BoxDecoration(
                  color: item.$3.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: item.$3.withValues(alpha: 0.35)),
                ),
                child: Column(
                  children: [
                    Icon(item.$2, color: item.$3, size: 26),
                    const SizedBox(height: 6),
                    Text(
                      item.$1,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      item.$4,
                      style: TextStyle(
                        fontSize: 11,
                        color: item.$3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrialDangerPreview extends StatelessWidget {
  const _TrialDangerPreview();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isDark ? AppTheme.trialGradientDark : AppTheme.trialGradientLight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.urgentOrange.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.urgentOrange,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Trial Danger Zone',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.urgentOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Adobe CC Trial',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.dangerRed.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'In 2 days • \$59.99',
                  style: TextStyle(
                    color: AppTheme.dangerRed,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarGesturePreview extends StatelessWidget {
  const _CalendarGesturePreview();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _DayChip(day: '12', dots: const [Color(0xFFE50914)]),
                _DayChip(
                  day: '15',
                  selected: true,
                  dots: const [Color(0xFF1DB954), Color(0xFF3B82F6)],
                ),
                _DayChip(day: '21', dots: const [Color(0xFFF97316)]),
                _DayChip(day: '28', dots: const []),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '→ Swipe: Pause',
                    style: TextStyle(
                      color: AppTheme.urgentOrange,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '← Swipe: Delete',
                    style: TextStyle(
                      color: AppTheme.dangerRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.dots,
    this.selected = false,
  });

  final String day;
  final List<Color> dots;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 52,
      decoration: BoxDecoration(
        color: selected
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            day,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final c in dots)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnalyticsBackupPreview extends StatelessWidget {
  const _AnalyticsBackupPreview();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.primary,
                  width: 10,
                ),
              ),
              child: const Center(
                child: Icon(Icons.pie_chart_rounded, size: 24),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Portable JSON Backups',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Export your full subscription list anytime and restore with Merge or Replace.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
