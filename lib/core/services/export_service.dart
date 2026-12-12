import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:drip_stop/core/utils/billing_calculator.dart';
import 'package:drip_stop/models/subscription_model.dart';

/// Generates RFC 5545 `.ics` calendar events and JSON backup archives offline.
class ExportService {
  ExportService._();

  static const int backupFormatVersion = 1;

  /// Builds a valid RFC 5545 `.ics` calendar payload for [sub] including a
  /// `VALARM` reminder and recurrence rule (for recurring paid plans).
  static String generateIcsContent(
    SubscriptionModel sub, {
    DateTime? now,
  }) {
    final renewal = BillingCalculator.nextRenewalDate(sub, now: now);
    final end = renewal.add(const Duration(days: 1));
    final dateFmt = DateFormat('yyyyMMdd');
    final stampFmt = DateFormat("yyyyMMdd'T'HHmmss'Z'");
    final dtStamp = stampFmt.format((now ?? DateTime.now()).toUtc());
    final uidSlug = sub.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final uid = 'dripstop-${sub.id ?? 0}-$uidSlug-${dateFmt.format(renewal)}@local';

    final amountStr = BillingCalculator.formatCurrency(sub.amount, sub.currency);
    final summary = sub.isTrial
        ? 'Cancel Trial: ${sub.name} ($amountStr)'
        : 'Renewal: ${sub.name} ($amountStr)';

    final descriptionParts = <String>[
      'Category: ${sub.category}',
      'Cycle: ${BillingCycle.label(sub.billingCycle)}',
      'Amount: $amountStr (${sub.currency})',
      if (sub.notes != null && sub.notes!.trim().isNotEmpty)
        'Notes: ${sub.notes!.trim()}',
    ];

    final rrule = _rruleForCycle(sub.billingCycle);
    final triggerDays = sub.reminderDays > 0 ? sub.reminderDays : 1;

    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//DripStop//Offline Subscription Tracker//EN',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:$uid',
      'DTSTAMP:$dtStamp',
      'DTSTART;VALUE=DATE:${dateFmt.format(renewal)}',
      'DTEND;VALUE=DATE:${dateFmt.format(end)}',
      'SUMMARY:${_escapeIcsText(summary)}',
      'DESCRIPTION:${_escapeIcsText(descriptionParts.join('\n'))}',
      if (rrule != null) 'RRULE:$rrule',
      'BEGIN:VALARM',
      'ACTION:DISPLAY',
      'DESCRIPTION:${_escapeIcsText(summary)}',
      'TRIGGER:-P${triggerDays}D',
      'END:VALARM',
      'END:VEVENT',
      'END:VCALENDAR',
    ];

    return '${lines.join('\r\n')}\r\n';
  }

  static String? _rruleForCycle(String cycle) {
    switch (cycle) {
      case BillingCycle.weekly:
        return 'FREQ=WEEKLY;INTERVAL=1';
      case BillingCycle.monthly:
        return 'FREQ=MONTHLY;INTERVAL=1';
      case BillingCycle.quarterly:
        return 'FREQ=MONTHLY;INTERVAL=3';
      case BillingCycle.yearly:
        return 'FREQ=YEARLY;INTERVAL=1';
      case BillingCycle.trial:
      default:
        return null;
    }
  }

  static String _escapeIcsText(String value) {
    return value
        .replaceAll('\\', '\\\\')
        .replaceAll(';', '\\;')
        .replaceAll(',', '\\,')
        .replaceAll('\r\n', '\\n')
        .replaceAll('\n', '\\n');
  }

  /// Writes an `.ics` file to temporary storage and opens Android's share sheet.
  static Future<String> exportSubscriptionIcs(SubscriptionModel sub) async {
    final tempDir = await getTemporaryDirectory();
    final safeName = sub.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final fileName = '${safeName.isEmpty ? 'subscription' : safeName}_renewal.ics';
    final file = File(p.join(tempDir.path, fileName));

    final ics = generateIcsContent(sub);
    await file.writeAsString(ics, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/calendar')],
      subject: '${sub.name} Renewal Reminder',
    );
    return file.path;
  }

  /// Serializes [subscriptions] into a versioned JSON backup string.
  static String encodeBackupJson(
    List<SubscriptionModel> subscriptions, {
    DateTime? exportedAt,
  }) {
    final payload = {
      'app': 'DripStop',
      'version': backupFormatVersion,
      'exported_at': (exportedAt ?? DateTime.now()).toIso8601String(),
      'count': subscriptions.length,
      'subscriptions': subscriptions.map((s) => s.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses a JSON backup string (either DripStop envelope or raw JSON list).
  static List<SubscriptionModel> decodeBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Backup JSON is empty.');
    }

    final dynamic decoded = jsonDecode(trimmed);
    List<dynamic> rawList;

    if (decoded is Map<String, dynamic>) {
      final list = decoded['subscriptions'];
      if (list is! List) {
        throw const FormatException(
          'Invalid backup format: missing "subscriptions" array.',
        );
      }
      rawList = list;
    } else if (decoded is List) {
      rawList = decoded;
    } else {
      throw const FormatException('Backup JSON must be an object or array.');
    }

    final items = <SubscriptionModel>[];
    for (final entry in rawList) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Each subscription entry must be a JSON object.');
      }
      if (!entry.containsKey('name') || !entry.containsKey('amount')) {
        throw const FormatException(
          'Subscription entry is missing required "name" or "amount" field.',
        );
      }
      items.add(SubscriptionModel.fromJson(entry).copyWith(clearId: true));
    }
    return items;
  }

  /// Saves a timestamped backup inside the app documents directory and shares it.
  static Future<String> exportJsonBackup(
    List<SubscriptionModel> subscriptions,
  ) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docsDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'dripstop_backup_$stamp.json';
    final file = File(p.join(backupDir.path, fileName));

    final jsonString = encodeBackupJson(subscriptions);
    await file.writeAsString(jsonString, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'DripStop Backup ($stamp)',
    );
    return file.path;
  }

  /// Lists previously saved local JSON backups newest-first.
  static Future<List<FileSystemEntity>> listLocalBackups() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docsDir.path, 'backups'));
    if (!await backupDir.exists()) {
      return const [];
    }
    final files = backupDir
        .listSync()
        .where((e) => e is File && e.path.endsWith('.json'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  static Future<String> readBackupFile(String path) async {
    final file = File(path);
    return file.readAsString();
  }
}
