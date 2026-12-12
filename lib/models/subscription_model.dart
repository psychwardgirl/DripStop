/// Supported billing cycles for subscriptions and trials.
class BillingCycle {
  BillingCycle._();

  static const String weekly = 'weekly';
  static const String monthly = 'monthly';
  static const String quarterly = 'quarterly';
  static const String yearly = 'yearly';
  static const String trial = 'trial';

  static const List<String> values = [
    weekly,
    monthly,
    quarterly,
    yearly,
    trial,
  ];

  static String label(String cycle) {
    switch (cycle) {
      case weekly:
        return 'Weekly';
      case monthly:
        return 'Monthly';
      case quarterly:
        return 'Quarterly';
      case yearly:
        return 'Yearly';
      case trial:
        return 'Free Trial';
      default:
        return 'Monthly';
    }
  }

  static String shortLabel(String cycle) {
    switch (cycle) {
      case weekly:
        return '/wk';
      case monthly:
        return '/mo';
      case quarterly:
        return '/qtr';
      case yearly:
        return '/yr';
      case trial:
        return 'trial';
      default:
        return '/mo';
    }
  }
}

/// Supported lifecycle statuses for a subscription record.
class SubscriptionStatus {
  SubscriptionStatus._();

  static const String active = 'active';
  static const String trial = 'trial';
  static const String paused = 'paused';
  static const String canceled = 'canceled';

  static const List<String> values = [
    active,
    trial,
    paused,
    canceled,
  ];

  static String label(String status) {
    switch (status) {
      case active:
        return 'Active';
      case trial:
        return 'Trial';
      case paused:
        return 'Paused';
      case canceled:
        return 'Canceled';
      default:
        return 'Active';
    }
  }
}

/// Built-in spending categories.
class SubscriptionCategory {
  SubscriptionCategory._();

  static const String entertainment = 'Entertainment';
  static const String cloudDev = 'Cloud & Dev';
  static const String productivity = 'Productivity';
  static const String utilities = 'Utilities';
  static const String fitness = 'Fitness';
  static const String other = 'Other';

  static const List<String> values = [
    entertainment,
    cloudDev,
    productivity,
    utilities,
    fitness,
    other,
  ];
}

/// Immutable representation of a subscription or recurring bill stored in SQLite.
class SubscriptionModel {
  const SubscriptionModel({
    this.id,
    required this.name,
    required this.category,
    required this.amount,
    this.currency = 'USD',
    required this.billingCycle,
    required this.startDate,
    this.reminderDays = 3,
    this.status = SubscriptionStatus.active,
    required this.colorHex,
    required this.iconKey,
    this.notes,
  });

  final int? id;
  final String name;
  final String category;
  final double amount;
  final String currency;
  final String billingCycle;
  final DateTime startDate;
  final int reminderDays;
  final String status;
  final String colorHex;
  final String iconKey;
  final String? notes;

  /// Whether this subscription counts toward active burn rate and upcoming reminders.
  bool get isActiveForBurn =>
      status == SubscriptionStatus.active || status == SubscriptionStatus.trial;

  /// Whether this item represents an active free trial.
  bool get isTrial =>
      (status == SubscriptionStatus.trial || billingCycle == BillingCycle.trial) &&
      status != SubscriptionStatus.paused &&
      status != SubscriptionStatus.canceled;

  SubscriptionModel copyWith({
    int? id,
    bool clearId = false,
    String? name,
    String? category,
    double? amount,
    String? currency,
    String? billingCycle,
    DateTime? startDate,
    int? reminderDays,
    String? status,
    String? colorHex,
    String? iconKey,
    String? notes,
    bool clearNotes = false,
  }) {
    return SubscriptionModel(
      id: clearId ? null : (id ?? this.id),
      name: name ?? this.name,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      billingCycle: billingCycle ?? this.billingCycle,
      startDate: startDate ?? this.startDate,
      reminderDays: reminderDays ?? this.reminderDays,
      status: status ?? this.status,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }

  /// Converts to a SQLite column map matching the `subscriptions` table schema.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'amount': amount,
      'currency': currency,
      'billing_cycle': billingCycle,
      'start_date': DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ).toIso8601String(),
      'reminder_days': reminderDays,
      'status': status,
      'color_hex': colorHex,
      'icon_key': iconKey,
      'notes': notes,
    };
  }

  factory SubscriptionModel.fromMap(Map<String, dynamic> map) {
    final rawDate = map['start_date'] as String? ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();

    final rawCycle = map['billing_cycle'] as String? ?? BillingCycle.monthly;
    final cycle = BillingCycle.values.contains(rawCycle)
        ? rawCycle
        : BillingCycle.monthly;

    final rawStatus = map['status'] as String? ?? SubscriptionStatus.active;
    final validStatus = SubscriptionStatus.values.contains(rawStatus)
        ? rawStatus
        : SubscriptionStatus.active;

    final rawCategory = map['category'] as String? ?? SubscriptionCategory.other;
    final validCategory = SubscriptionCategory.values.contains(rawCategory)
        ? rawCategory
        : SubscriptionCategory.other;

    return SubscriptionModel(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String? ?? 'Subscription',
      category: validCategory,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] as String? ?? 'USD',
      billingCycle: cycle,
      startDate: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      reminderDays: (map['reminder_days'] as num?)?.toInt() ?? 3,
      status: validStatus,
      colorHex: map['color_hex'] as String? ?? '#4F46E5',
      iconKey: map['icon_key'] as String? ?? 'subscriptions',
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) =>
      SubscriptionModel.fromMap(json);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SubscriptionModel &&
        other.id == id &&
        other.name == name &&
        other.category == category &&
        other.amount == amount &&
        other.currency == currency &&
        other.billingCycle == billingCycle &&
        other.startDate == startDate &&
        other.reminderDays == reminderDays &&
        other.status == status &&
        other.colorHex == colorHex &&
        other.iconKey == iconKey &&
        other.notes == notes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        category,
        amount,
        currency,
        billingCycle,
        startDate,
        reminderDays,
        status,
        colorHex,
        iconKey,
        notes,
      );
}
