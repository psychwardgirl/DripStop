import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drip_stop/core/constants/app_presets.dart';
import 'package:drip_stop/core/constants/app_theme.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';
import 'package:drip_stop/providers/subscription_provider.dart';

/// Modal bottom sheet for adding a new subscription (via 29 quick-pick presets
/// or custom inputs) or editing an existing one, with a live annualized impact preview.
class AddEditSheet extends ConsumerStatefulWidget {
  const AddEditSheet({
    super.key,
    this.existing,
    this.initialDate,
  });

  final SubscriptionModel? existing;
  final DateTime? initialDate;

  static Future<void> show(
    BuildContext context, {
    SubscriptionModel? existing,
    DateTime? initialDate,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddEditSheet(
        existing: existing,
        initialDate: initialDate,
      ),
    );
  }

  @override
  ConsumerState<AddEditSheet> createState() => _AddEditSheetState();
}

class _AddEditSheetState extends ConsumerState<AddEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  final TextEditingController _presetSearchController = TextEditingController();

  late String _currency;
  late String _category;
  late String _billingCycle;
  late DateTime _startDate;
  late int _reminderDays;
  late String _status;
  late String _colorHex;
  late String _iconKey;
  String _presetFilter = '';
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _currency = existing?.currency ?? 'USD';
    _category = existing?.category ?? SubscriptionCategory.entertainment;
    _billingCycle = existing?.billingCycle ?? BillingCycle.monthly;
    _startDate = existing?.startDate ?? widget.initialDate ?? DateTime.now();
    _reminderDays = existing?.reminderDays ?? 3;
    _status = existing?.status ?? SubscriptionStatus.active;
    _colorHex = existing?.colorHex ?? AppPresets.presetColors.first;
    _iconKey = existing?.iconKey ?? 'subscriptions';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _presetSearchController.dispose();
    super.dispose();
  }

  void _applyPreset(ServicePreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _nameController.text = preset.name;
      _amountController.text = preset.defaultAmount.toStringAsFixed(2);
      _category = preset.category;
      _billingCycle = preset.billingCycle;
      _colorHex = preset.colorHex;
      _iconKey = preset.iconKey;
      if (_billingCycle == BillingCycle.trial) {
        _status = SubscriptionStatus.trial;
      } else if (_status == SubscriptionStatus.trial) {
        _status = SubscriptionStatus.active;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  SubscriptionModel _buildDraftModel() {
    final parsedAmount =
        double.tryParse(_amountController.text.replaceAll(',', '.').trim()) ??
            0.0;
    final notesText = _notesController.text.trim();
    return SubscriptionModel(
      id: widget.existing?.id,
      name: _nameController.text.trim().isEmpty
          ? 'Draft'
          : _nameController.text.trim(),
      category: _category,
      amount: parsedAmount < 0 ? 0.0 : parsedAmount,
      currency: _currency,
      billingCycle: _billingCycle,
      startDate: DateTime(_startDate.year, _startDate.month, _startDate.day),
      reminderDays: _reminderDays,
      status: _status,
      colorHex: _colorHex,
      iconKey: _iconKey,
      notes: notesText.isEmpty ? null : notesText,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final model = _buildDraftModel();

    final notifier = ref.read(subscriptionProvider.notifier);
    if (_isEditing) {
      await notifier.updateSubscription(model);
    } else {
      await notifier.addSubscription(model);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final id = widget.existing?.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete subscription?'),
        content: Text(
          'Remove "${widget.existing!.name}" and cancel its scheduled reminders?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(subscriptionProvider.notifier).deleteSubscription(id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final filteredPresets = AppPresets.services.where((p) {
      if (_presetFilter.isEmpty) return true;
      final q = _presetFilter.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();

    final draft = _buildDraftModel();
    final nextRenewal = BillingCalculator.nextRenewalDate(draft);
    final reminderDay = DateTime(
      nextRenewal.year,
      nextRenewal.month,
      nextRenewal.day - _reminderDays,
    );
    final monthlyImpact = BillingCalculator.monthlyEquivalent(draft);
    final yearlyImpact = BillingCalculator.yearlyEquivalent(draft);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Subscription' : 'Add Subscription',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      onPressed: _delete,
                      tooltip: 'Delete',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.dangerRed,
                      ),
                    ),
                ],
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Quick-Pick Presets',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${filteredPresets.length} templates',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _presetSearchController,
                  onChanged: (val) => setState(() => _presetFilter = val),
                  decoration: InputDecoration(
                    hintText: 'Filter presets (Netflix, iCloud, Gym...)',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _presetFilter.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _presetSearchController.clear();
                              setState(() => _presetFilter = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 98,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filteredPresets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final preset = filteredPresets[index];
                      final presetColor =
                          AppPresets.parseHexColor(preset.colorHex);
                      final isSelected =
                          _nameController.text.trim() == preset.name;
                      return InkWell(
                        onTap: () => _applyPreset(preset),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 96,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? presetColor.withValues(alpha: 0.14)
                                : colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? presetColor
                                  : colorScheme.outlineVariant
                                      .withValues(alpha: 0.45),
                              width: isSelected ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                AppPresets.iconForKey(preset.iconKey),
                                color: presetColor,
                                size: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preset.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${BillingCalculator.formatCurrency(preset.defaultAmount, 'USD')}${BillingCycle.shortLabel(preset.billingCycle)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Service Name',
                  hintText: 'e.g. Netflix, iCloud+, Gym',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a service name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _amountController,
                      onChanged: (_) => setState(() {}),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        prefixText: AppPresets.currencySymbol(_currency),
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(
                          (value ?? '').replaceAll(',', '.').trim(),
                        );
                        if (parsed == null || parsed < 0) {
                          return 'Valid amount';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _currency,
                      decoration: const InputDecoration(labelText: 'Currency'),
                      items: AppPresets.supportedCurrencies
                          .map(
                            (code) => DropdownMenuItem(
                              value: code,
                              child: Text(code),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _currency = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Category',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SubscriptionCategory.values.map((cat) {
                  final selected = _category == cat;
                  final catColor = AppTheme.colorForCategory(cat);
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    selectedColor: catColor.withValues(alpha: 0.2),
                    avatar: Icon(
                      Icons.circle,
                      size: 10,
                      color: catColor,
                    ),
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Billing Cycle',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BillingCycle.values.map((cycle) {
                  return ChoiceChip(
                    label: Text(BillingCycle.label(cycle)),
                    selected: _billingCycle == cycle,
                    onSelected: (_) {
                      setState(() {
                        _billingCycle = cycle;
                        if (cycle == BillingCycle.trial) {
                          _status = SubscriptionStatus.trial;
                        } else if (_status == SubscriptionStatus.trial) {
                          _status = SubscriptionStatus.active;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: _billingCycle == BillingCycle.trial
                        ? 'Trial Renewal Date'
                        : 'Start / Billing Anchor',
                    suffixIcon: const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                    ),
                  ),
                  child: Text(
                    BillingCalculator.weekdayMonthDayYear.format(_startDate),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Reminder Lead Time',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('1 day before')),
                  ButtonSegment(value: 3, label: Text('3 days before')),
                  ButtonSegment(value: 7, label: Text('7 days before')),
                ],
                selected: {_reminderDays},
                onSelectionChanged: (set) {
                  setState(() => _reminderDays = set.first);
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Status',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SubscriptionStatus.values.map((status) {
                  return ChoiceChip(
                    label: Text(SubscriptionStatus.label(status)),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Color & Icon',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppPresets.presetColors.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final hex = AppPresets.presetColors[index];
                    final color = AppPresets.parseHexColor(hex);
                    final selected =
                        _colorHex.toUpperCase() == hex.toUpperCase();
                    return GestureDetector(
                      onTap: () => setState(() => _colorHex = hex),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppPresets.presetIcons.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final entry =
                        AppPresets.presetIcons.entries.elementAt(index);
                    final selected = _iconKey == entry.key;
                    final accent = AppPresets.parseHexColor(_colorHex);
                    return InkWell(
                      onTap: () => setState(() => _iconKey = entry.key),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.16)
                              : colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? accent
                                : colorScheme.outlineVariant
                                    .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          color: selected
                              ? accent
                              : colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Plan tier, cancellation link reminder, etc.',
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.insights_rounded,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Burn Impact Preview',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      draft.isActiveForBurn
                          ? '${BillingCalculator.formatCurrency(monthlyImpact, _currency)}/mo • ${BillingCalculator.formatCurrency(yearlyImpact, _currency)}/yr'
                          : 'Excluded from burn rate (${SubscriptionStatus.label(_status)})',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      draft.isActiveForBurn
                          ? 'Next renewal: ${BillingCalculator.shortMonthDay.format(nextRenewal)} • Alert 9:00 AM on ${BillingCalculator.shortMonthDay.format(reminderDay)}'
                          : 'Notifications paused while inactive',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon:
                      Icon(_isEditing ? Icons.save_rounded : Icons.add_rounded),
                  label: Text(
                    _isEditing ? 'Save Changes' : 'Add Subscription',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
