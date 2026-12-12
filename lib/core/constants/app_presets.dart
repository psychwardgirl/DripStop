import 'package:flutter/material.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Quick-pick template for adding popular subscriptions in one tap.
class ServicePreset {
  const ServicePreset({
    required this.name,
    required this.category,
    required this.defaultAmount,
    required this.billingCycle,
    required this.colorHex,
    required this.iconKey,
  });

  final String name;
  final String category;
  final double defaultAmount;
  final String billingCycle;
  final String colorHex;
  final String iconKey;
}

/// 28+ built-in offline service templates.
class AppPresets {
  AppPresets._();

  static const List<ServicePreset> services = [
    ServicePreset(
      name: 'Netflix',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 15.49,
      billingCycle: BillingCycle.monthly,
      colorHex: '#E50914',
      iconKey: 'movie',
    ),
    ServicePreset(
      name: 'Spotify',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 11.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#1DB954',
      iconKey: 'music',
    ),
    ServicePreset(
      name: 'YouTube Premium',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 13.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#FF0000',
      iconKey: 'play_circle',
    ),
    ServicePreset(
      name: 'Disney+',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 13.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#113CCF',
      iconKey: 'movie',
    ),
    ServicePreset(
      name: 'Apple TV+',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 9.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#1C1C1E',
      iconKey: 'tv',
    ),
    ServicePreset(
      name: 'Max',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 16.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#002BE7',
      iconKey: 'movie',
    ),
    ServicePreset(
      name: 'Amazon Prime',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 139.00,
      billingCycle: BillingCycle.yearly,
      colorHex: '#00A8E1',
      iconKey: 'shopping_bag',
    ),
    ServicePreset(
      name: 'Twitch Turbo',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 11.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#9146FF',
      iconKey: 'live_tv',
    ),
    ServicePreset(
      name: 'PlayStation Plus',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 79.99,
      billingCycle: BillingCycle.yearly,
      colorHex: '#003791',
      iconKey: 'gamepad',
    ),
    ServicePreset(
      name: 'Xbox Game Pass',
      category: SubscriptionCategory.entertainment,
      defaultAmount: 19.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#107C10',
      iconKey: 'gamepad',
    ),
    ServicePreset(
      name: 'iCloud+',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 2.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#007AFF',
      iconKey: 'cloud',
    ),
    ServicePreset(
      name: 'Google One',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 9.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#4285F4',
      iconKey: 'cloud',
    ),
    ServicePreset(
      name: 'Dropbox Plus',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 11.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#0061FF',
      iconKey: 'folder',
    ),
    ServicePreset(
      name: 'GitHub Copilot',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 10.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#24292F',
      iconKey: 'code',
    ),
    ServicePreset(
      name: 'AWS Cloud',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 25.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#FF9900',
      iconKey: 'dns',
    ),
    ServicePreset(
      name: 'Vercel Pro',
      category: SubscriptionCategory.cloudDev,
      defaultAmount: 20.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#18181B',
      iconKey: 'bolt',
    ),
    ServicePreset(
      name: 'ChatGPT Plus',
      category: SubscriptionCategory.productivity,
      defaultAmount: 20.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#10A37F',
      iconKey: 'auto_awesome',
    ),
    ServicePreset(
      name: 'Claude Pro',
      category: SubscriptionCategory.productivity,
      defaultAmount: 20.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#D97757',
      iconKey: 'auto_awesome',
    ),
    ServicePreset(
      name: 'Adobe CC',
      category: SubscriptionCategory.productivity,
      defaultAmount: 59.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#FA0F00',
      iconKey: 'brush',
    ),
    ServicePreset(
      name: 'Notion Plus',
      category: SubscriptionCategory.productivity,
      defaultAmount: 10.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#37352F',
      iconKey: 'note',
    ),
    ServicePreset(
      name: 'Microsoft 365',
      category: SubscriptionCategory.productivity,
      defaultAmount: 99.99,
      billingCycle: BillingCycle.yearly,
      colorHex: '#D83B01',
      iconKey: 'work',
    ),
    ServicePreset(
      name: '1Password',
      category: SubscriptionCategory.productivity,
      defaultAmount: 35.88,
      billingCycle: BillingCycle.yearly,
      colorHex: '#0A6CFF',
      iconKey: 'lock',
    ),
    ServicePreset(
      name: 'Figma Pro',
      category: SubscriptionCategory.productivity,
      defaultAmount: 15.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#A259FF',
      iconKey: 'design_services',
    ),
    ServicePreset(
      name: 'Gym Membership',
      category: SubscriptionCategory.fitness,
      defaultAmount: 39.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#EF4444',
      iconKey: 'fitness_center',
    ),
    ServicePreset(
      name: 'Strava',
      category: SubscriptionCategory.fitness,
      defaultAmount: 11.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#FC4C02',
      iconKey: 'directions_run',
    ),
    ServicePreset(
      name: 'Peloton',
      category: SubscriptionCategory.fitness,
      defaultAmount: 24.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#DF1C2F',
      iconKey: 'directions_bike',
    ),
    ServicePreset(
      name: 'Internet / Fiber',
      category: SubscriptionCategory.utilities,
      defaultAmount: 65.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#0EA5E9',
      iconKey: 'wifi',
    ),
    ServicePreset(
      name: 'Mobile Plan',
      category: SubscriptionCategory.utilities,
      defaultAmount: 45.00,
      billingCycle: BillingCycle.monthly,
      colorHex: '#14B8A6',
      iconKey: 'smartphone',
    ),
    ServicePreset(
      name: 'VPN Service',
      category: SubscriptionCategory.utilities,
      defaultAmount: 12.99,
      billingCycle: BillingCycle.monthly,
      colorHex: '#4687FF',
      iconKey: 'shield',
    ),
  ];

  static const Map<String, IconData> presetIcons = {
    'movie': Icons.movie_rounded,
    'music': Icons.music_note_rounded,
    'play_circle': Icons.play_circle_fill_rounded,
    'tv': Icons.tv_rounded,
    'live_tv': Icons.live_tv_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'gamepad': Icons.sports_esports_rounded,
    'cloud': Icons.cloud_rounded,
    'folder': Icons.folder_rounded,
    'code': Icons.code_rounded,
    'dns': Icons.dns_rounded,
    'bolt': Icons.bolt_rounded,
    'auto_awesome': Icons.auto_awesome_rounded,
    'brush': Icons.brush_rounded,
    'note': Icons.description_rounded,
    'work': Icons.work_rounded,
    'lock': Icons.lock_rounded,
    'design_services': Icons.design_services_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'directions_run': Icons.directions_run_rounded,
    'directions_bike': Icons.directions_bike_rounded,
    'wifi': Icons.wifi_rounded,
    'smartphone': Icons.smartphone_rounded,
    'shield': Icons.shield_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'credit_card': Icons.credit_card_rounded,
    'newspaper': Icons.newspaper_rounded,
    'school': Icons.school_rounded,
  };

  static const List<String> presetColors = [
    '#E50914',
    '#1DB954',
    '#007AFF',
    '#10A37F',
    '#4F46E5',
    '#A259FF',
    '#FF9900',
    '#D97757',
    '#0EA5E9',
    '#14B8A6',
    '#FC4C02',
    '#24292F',
  ];

  static const List<String> supportedCurrencies = [
    'USD',
    'EUR',
    'GBP',
    'MYR',
    'SGD',
    'JPY',
    'CAD',
    'AUD',
    'INR',
  ];

  static IconData iconForKey(String key) {
    return presetIcons[key] ?? Icons.subscriptions_rounded;
  }

  static Color parseHexColor(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return const Color(0xFF4F46E5);
  }

  static String currencySymbol(String code) {
    switch (code.toUpperCase()) {
      case 'USD':
      case 'CAD':
      case 'AUD':
      case 'SGD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'MYR':
        return 'RM ';
      case 'JPY':
        return '¥';
      case 'INR':
        return '₹';
      default:
        return '$code ';
    }
  }

  /// Generates realistic offline demo data anchored relative to [now].
  static List<SubscriptionModel> buildDemoSubscriptions({DateTime? now}) {
    final base = now ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);

    return [
      SubscriptionModel(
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
        notes: '7-day Creative Cloud trial — cancel if unused',
      ),
      SubscriptionModel(
        name: 'Claude Pro',
        category: SubscriptionCategory.productivity,
        amount: 20.00,
        currency: 'USD',
        billingCycle: BillingCycle.trial,
        startDate: today.add(const Duration(days: 4)),
        reminderDays: 3,
        status: SubscriptionStatus.trial,
        colorHex: '#D97757',
        iconKey: 'auto_awesome',
        notes: 'Pro trial converts to monthly billing',
      ),
      SubscriptionModel(
        name: 'Spotify',
        category: SubscriptionCategory.entertainment,
        amount: 11.99,
        currency: 'USD',
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(today.year, today.month - 1, today.day + 1),
        reminderDays: 3,
        status: SubscriptionStatus.active,
        colorHex: '#1DB954',
        iconKey: 'music',
        notes: 'Individual plan',
      ),
      SubscriptionModel(
        name: 'Gym Membership',
        category: SubscriptionCategory.fitness,
        amount: 12.50,
        currency: 'USD',
        billingCycle: BillingCycle.weekly,
        startDate: today.subtract(const Duration(days: 4)),
        reminderDays: 1,
        status: SubscriptionStatus.active,
        colorHex: '#EF4444',
        iconKey: 'fitness_center',
        notes: 'Weekly studio pass',
      ),
      SubscriptionModel(
        name: 'Google One',
        category: SubscriptionCategory.cloudDev,
        amount: 9.99,
        currency: 'USD',
        billingCycle: BillingCycle.monthly,
        startDate: DateTime(today.year, today.month - 2, today.day + 8),
        reminderDays: 3,
        status: SubscriptionStatus.active,
        colorHex: '#4285F4',
        iconKey: 'cloud',
        notes: '2 TB cloud storage',
      ),
      SubscriptionModel(
        name: 'VPN Service',
        category: SubscriptionCategory.utilities,
        amount: 29.97,
        currency: 'USD',
        billingCycle: BillingCycle.quarterly,
        startDate: DateTime(today.year, today.month - 3, today.day + 14),
        reminderDays: 7,
        status: SubscriptionStatus.active,
        colorHex: '#4687FF',
        iconKey: 'shield',
        notes: 'Quarterly privacy plan',
      ),
      SubscriptionModel(
        name: 'Amazon Prime',
        category: SubscriptionCategory.entertainment,
        amount: 139.00,
        currency: 'USD',
        billingCycle: BillingCycle.yearly,
        startDate: DateTime(today.year - 1, today.month, today.day + 20),
        reminderDays: 7,
        status: SubscriptionStatus.active,
        colorHex: '#00A8E1',
        iconKey: 'shopping_bag',
        notes: 'Annual membership',
      ),
      SubscriptionModel(
        name: 'Peloton',
        category: SubscriptionCategory.fitness,
        amount: 24.00,
        currency: 'USD',
        billingCycle: BillingCycle.monthly,
        startDate: today.subtract(const Duration(days: 10)),
        reminderDays: 3,
        status: SubscriptionStatus.paused,
        colorHex: '#DF1C2F',
        iconKey: 'directions_bike',
        notes: 'Paused for summer travel',
      ),
    ];
  }
}
