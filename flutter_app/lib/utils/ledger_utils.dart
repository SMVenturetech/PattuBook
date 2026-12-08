import 'package:intl/intl.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';

const List<String> weekdayShortNames = [
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];

String ordinalDay(int n) {
  final mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 13) return '${n}th';
  switch (n % 10) {
    case 1:
      return '${n}st';
    case 2:
      return '${n}nd';
    case 3:
      return '${n}rd';
    default:
      return '${n}th';
  }
}

String monthKeyOf(DateTime dt) {
  final local = dt.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}';
}

String formatMonthLabel(String monthKey) {
  final parts = monthKey.split('-');
  if (parts.length != 2) return monthKey;
  final y = int.tryParse(parts[0]) ?? DateTime.now().year;
  final m = int.tryParse(parts[1]) ?? DateTime.now().month;
  return DateFormat('MMMM yyyy').format(DateTime(y, m, 1));
}

String shortColLabel(String key) {
  if (key.startsWith('W:')) return weekRangeLabelFromKey(key);
  final parts = key.split('-');
  if (parts.length != 2) return key;
  final y = int.tryParse(parts[0]) ?? DateTime.now().year;
  final m = int.tryParse(parts[1]) ?? DateTime.now().month;
  final mon = DateFormat('MMM').format(DateTime(y, m, 1));
  return "$mon '${y.toString().substring(2)}";
}

DateTime weekStartSunday(DateTime dt) {
  final local = DateTime(dt.year, dt.month, dt.day);
  final daysFromSun = local.weekday % 7; // Sun=0, Mon=1..Sat=6
  return local.subtract(Duration(days: daysFromSun));
}

String weekKeyOf(DateTime dt) {
  final s = weekStartSunday(dt.toLocal());
  return 'W:${s.year}-${s.month.toString().padLeft(2, '0')}-${s.day.toString().padLeft(2, '0')}';
}

String weekRangeLabelFromKey(String wkKey) {
  final raw = wkKey.startsWith('W:') ? wkKey.substring(2) : wkKey;
  final parts = raw.split('-');
  if (parts.length != 3) return wkKey;
  final y = int.tryParse(parts[0]) ?? DateTime.now().year;
  final m = int.tryParse(parts[1]) ?? 1;
  final d = int.tryParse(parts[2]) ?? 1;
  final s = DateTime(y, m, d);
  final e = s.add(const Duration(days: 6));
  final sm = DateFormat('MMM').format(s);
  final em = DateFormat('MMM').format(e);
  if (s.month == e.month) {
    return '${s.day}–${e.day} $sm';
  }
  return '${s.day} $sm–${e.day} $em';
}

String weekCompactLabel({DateTime? now}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final s = weekStartSunday(ref);
  final e = s.add(const Duration(days: 6));
  return 'Sun ${s.day}–Sat ${e.day}';
}

String monthCompactLabel({DateTime? now}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final lastDay = DateTime(ref.year, ref.month + 1, 0).day;
  final mon = DateFormat('MMM').format(ref);
  return '1–$lastDay $mon';
}

String formatPaise(int paise, {bool signed = false}) {
  final abs = paise.abs();
  final hasDecimals = abs % 100 != 0;
  final formatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: hasDecimals ? 2 : 0,
  );
  final formatted = formatter.format(abs / 100.0);
  if (!signed) return formatted;
  if (paise > 0) return '+$formatted';
  if (paise < 0) return '-$formatted';
  return '₹0';
}

bool isInPeriod(DateTime dt, PeriodKind period, {DateTime? now}) {
  if (period == PeriodKind.allTime) return true;
  final ref = (now ?? DateTime.now()).toLocal();
  final local = dt.toLocal();
  if (period == PeriodKind.weekly) {
    final start = weekStartSunday(ref);
    final end = start.add(const Duration(days: 7));
    return !local.isBefore(start) && local.isBefore(end);
  }
  return local.year == ref.year && local.month == ref.month;
}

CustomerSummary computeCustomerSummary(
  Customer customer,
  List<LedgerEntry> allEntries, {
  DateTime? now,
}) {
  final list = allEntries
      .where((e) => e.customerId == customer.id)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int totalCredit = 0;
  int totalPaid = 0;
  int weekCredit = 0;
  int weekPaid = 0;
  int monthCredit = 0;
  int monthPaid = 0;

  for (final e in list) {
    if (e.isCredit) {
      totalCredit += e.amountPaise;
    } else {
      totalPaid += e.amountPaise;
    }
    if (isInPeriod(e.createdAt, PeriodKind.weekly, now: now)) {
      if (e.isCredit) {
        weekCredit += e.amountPaise;
      } else {
        weekPaid += e.amountPaise;
      }
    }
    if (isInPeriod(e.createdAt, PeriodKind.monthly, now: now)) {
      if (e.isCredit) {
        monthCredit += e.amountPaise;
      } else {
        monthPaid += e.amountPaise;
      }
    }
  }

  return CustomerSummary(
    customer: customer,
    entries: list,
    totalCreditPaise: totalCredit,
    totalPaidPaise: totalPaid,
    week: PeriodTotals(creditPaise: weekCredit, paidPaise: weekPaid),
    month: PeriodTotals(creditPaise: monthCredit, paidPaise: monthPaid),
  );
}

ShopTotals computeShopTotals(
  List<Customer> customers,
  List<LedgerEntry> entries,
  PeriodKind period, {
  DateTime? now,
}) {
  final partyById = {for (final c in customers) c.id: c};
  int allTimeReceivable = 0;
  int allTimePayable = 0;
  int allTimeCustAdvance = 0;
  int allTimeVendAdvance = 0;
  int periodReceivable = 0;
  int periodPayable = 0;

  for (final c in customers) {
    final summary = computeCustomerSummary(c, entries, now: now);
    if (c.isVendor) {
      if (summary.netPaise > 0) {
        allTimePayable += summary.netPaise;
      } else if (summary.netPaise < 0) {
        allTimeVendAdvance += summary.netPaise.abs();
      }
      if (period == PeriodKind.weekly && summary.week.netPaise > 0) {
        periodPayable += summary.week.netPaise;
      } else if (period == PeriodKind.monthly && summary.month.netPaise > 0) {
        periodPayable += summary.month.netPaise;
      }
    } else {
      if (summary.netPaise > 0) {
        allTimeReceivable += summary.netPaise;
      } else if (summary.netPaise < 0) {
        allTimeCustAdvance += summary.netPaise.abs();
      }
      if (period == PeriodKind.weekly && summary.week.netPaise > 0) {
        periodReceivable += summary.week.netPaise;
      } else if (period == PeriodKind.monthly && summary.month.netPaise > 0) {
        periodReceivable += summary.month.netPaise;
      }
    }
  }

  int custCredit = 0;
  int custPaid = 0;
  int vendBills = 0;
  int vendPaid = 0;
  for (final e in entries) {
    if (!isInPeriod(e.createdAt, period, now: now)) continue;
    final p = partyById[e.customerId];
    if (p?.isVendor == true) {
      if (e.isCredit) {
        vendBills += e.amountPaise;
      } else {
        vendPaid += e.amountPaise;
      }
    } else {
      if (e.isCredit) {
        custCredit += e.amountPaise;
      } else {
        custPaid += e.amountPaise;
      }
    }
  }

  return ShopTotals(
    headlineReceivablePaise:
        period == PeriodKind.allTime ? allTimeReceivable : periodReceivable,
    headlinePayablePaise:
        period == PeriodKind.allTime ? allTimePayable : periodPayable,
    allTimeReceivablePaise: allTimeReceivable,
    allTimePayablePaise: allTimePayable,
    allTimeCustAdvancePaise: allTimeCustAdvance,
    allTimeVendAdvancePaise: allTimeVendAdvance,
    customerPeriodTotals: PeriodTotals(
      creditPaise: custCredit,
      paidPaise: custPaid,
    ),
    vendorPeriodTotals: PeriodTotals(
      creditPaise: vendBills,
      paidPaise: vendPaid,
    ),
  );
}

FifoResult computeFifoCreditDetails(
  String customerId,
  List<LedgerEntry> allEntries,
) {
  final list = allEntries
      .where((e) => e.customerId == customerId)
      .toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  int remainingPaid = 0;
  final credits = <LedgerEntry>[];
  for (final e in list) {
    if (!e.isCredit) {
      remainingPaid += e.amountPaise;
    } else {
      credits.add(e);
    }
  }

  final allocations = <FifoCreditAllocation>[];
  for (final c in credits) {
    final cleared =
        c.amountPaise < remainingPaid ? c.amountPaise : remainingPaid;
    remainingPaid -= cleared;
    allocations.add(
      FifoCreditAllocation(
        entry: c,
        clearedPaise: cleared,
        unpaidPaise: c.amountPaise - cleared,
      ),
    );
  }
  return FifoResult(
    credits: allocations,
    excessAdvancePaise: remainingPaid,
  );
}

DueStatus? computeDueStatus(
  Customer party,
  CustomerSummary summary,
  List<LedgerEntry> allEntries, {
  DateTime? now,
}) {
  if (party.dueType == DueScheduleType.none || summary.netPaise <= 0) {
    return null;
  }
  final fifo = computeFifoCreditDetails(party.id, allEntries);
  FifoCreditAllocation? oldestUnpaid;
  for (final a in fifo.credits) {
    if (a.unpaidPaise > 0) {
      oldestUnpaid = a;
      break;
    }
  }
  if (oldestUnpaid == null) return null;

  final billDate = oldestUnpaid.entry.createdAt.toLocal();
  final ref = (now ?? DateTime.now()).toLocal();
  final today = DateTime(ref.year, ref.month, ref.day);
  late DateTime dueDate;

  if (party.dueType == DueScheduleType.monthlyDay) {
    final day = party.dueDay.clamp(1, 28);
    dueDate = DateTime(billDate.year, billDate.month + 1, day);
  } else {
    final targetWd = party.dueDay.clamp(0, 6);
    final wkStart = weekStartSunday(billDate);
    dueDate = wkStart.add(Duration(days: targetWd));
    final billDayOnly = DateTime(billDate.year, billDate.month, billDate.day);
    if (dueDate.isBefore(billDayOnly)) {
      dueDate = dueDate.add(const Duration(days: 7));
    }
  }

  final diffDays = today.difference(dueDate).inDays;
  final dateStr = DateFormat('d MMM').format(dueDate);
  if (diffDays > 0) {
    return DueStatus(
      isOverdue: true,
      isDueToday: false,
      dueDate: dueDate,
      label: 'Overdue • $dateStr',
      daysOverdue: diffDays,
    );
  }
  if (diffDays == 0) {
    return DueStatus(
      isOverdue: false,
      isDueToday: true,
      dueDate: dueDate,
      label: 'Due Today ($dateStr)',
      daysOverdue: 0,
    );
  }
  return DueStatus(
    isOverdue: false,
    isDueToday: false,
    dueDate: dueDate,
    label: 'Due $dateStr',
    daysOverdue: diffDays,
  );
}

class DueNotificationItem {
  final Customer party;
  final CustomerSummary summary;
  final DueStatus due;

  const DueNotificationItem({
    required this.party,
    required this.summary,
    required this.due,
  });
}

List<DueNotificationItem> getDueNotifications(
  List<Customer> customers,
  List<LedgerEntry> entries, {
  DateTime? now,
}) {
  final items = <DueNotificationItem>[];
  for (final p in customers) {
    final st = computeCustomerSummary(p, entries, now: now);
    final due = computeDueStatus(p, st, entries, now: now);
    if (due != null && (due.isOverdue || due.isDueToday || due.daysOverdue >= -3)) {
      items.add(DueNotificationItem(party: p, summary: st, due: due));
    }
  }
  items.sort((a, b) => b.due.daysOverdue.compareTo(a.due.daysOverdue));
  return items;
}

List<String> availableInvoiceMonths(List<LedgerEntry> entries, {DateTime? now}) {
  final set = <String>{monthKeyOf(now ?? DateTime.now())};
  for (final e in entries) {
    set.add(monthKeyOf(e.createdAt));
  }
  final list = set.toList()..sort((a, b) => b.compareTo(a));
  return list;
}

StatementData computeStatementData({
  required Customer party,
  required List<LedgerEntry> allEntries,
  required StatementMode mode,
  required String monthKey,
  required DateTime cutoffDate,
}) {
  final entries = allEntries
      .where((e) => e.customerId == party.id)
      .toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  if (mode == StatementMode.fifoUnpaid) {
    final fifo = computeFifoCreditDetails(party.id, allEntries);
    final unpaidItems = fifo.credits.where((c) => c.unpaidPaise > 0).toList();
    final totalUnpaid =
        unpaidItems.fold<int>(0, (sum, c) => sum + c.unpaidPaise);
    final closing = totalUnpaid - fifo.excessAdvancePaise;
    return StatementData(
      party: party,
      periodLabel: 'All Unpaid (FIFO)',
      openingPaise: 0,
      entries: unpaidItems
          .map(
            (u) => u.entry.copyWith(
              amountPaise: u.unpaidPaise,
              qtyNote: u.clearedPaise > 0
                  ? 'Part paid ${formatPaise(u.clearedPaise)}${u.entry.qtyNote.isNotEmpty ? ' • ${u.entry.qtyNote}' : ''}'
                  : u.entry.qtyNote,
            ),
          )
          .toList(),
      creditTotalPaise: totalUnpaid,
      paidTotalPaise: fifo.excessAdvancePaise,
      closingPaise: closing,
      isFifoUnpaidView: true,
    );
  }

  late DateTime start;
  late DateTime end;
  late String periodLabel;

  if (mode == StatementMode.dueCycle) {
    final cut = DateTime(cutoffDate.year, cutoffDate.month, cutoffDate.day);
    if (party.dueType == DueScheduleType.monthlyDay) {
      final day = party.dueDay.clamp(1, 28);
      start = DateTime(cut.year, cut.month - 1, day + 1);
    } else {
      start = DateTime(cut.year, cut.month - 1, 1);
    }
    end = cut.add(const Duration(days: 1));
    final df = DateFormat('dd MMM');
    periodLabel = '${df.format(start)} – ${df.format(cut)}';
  } else {
    final parts = monthKey.split('-');
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    start = DateTime(year, month, 1);
    end = DateTime(year, month + 1, 1);
    periodLabel = formatMonthLabel(monthKey);
  }

  int openingPaise = 0;
  final periodEntries = <LedgerEntry>[];
  int creditTotal = 0;
  int paidTotal = 0;

  for (final e in entries) {
    final local = e.createdAt.toLocal();
    if (local.isBefore(start)) {
      openingPaise += e.isCredit ? e.amountPaise : -e.amountPaise;
    } else if (!local.isBefore(start) && local.isBefore(end)) {
      periodEntries.add(e);
      if (e.isCredit) {
        creditTotal += e.amountPaise;
      } else {
        paidTotal += e.amountPaise;
      }
    }
  }

  return StatementData(
    party: party,
    periodLabel: periodLabel,
    openingPaise: openingPaise,
    entries: periodEntries,
    creditTotalPaise: creditTotal,
    paidTotalPaise: paidTotal,
    closingPaise: openingPaise + creditTotal - paidTotal,
  );
}

// =========================================================================
// Matrix Helpers (Newest -> Oldest consistently)
// =========================================================================
class PeriodMatrixBucket {
  final String key;
  final String label;
  final int creditPaise;
  final int paidPaise;
  final List<LedgerEntry> entries;

  const PeriodMatrixBucket({
    required this.key,
    required this.label,
    required this.creditPaise,
    required this.paidPaise,
    required this.entries,
  });

  int get netPaise => creditPaise - paidPaise;
}

({String key, String label}) periodKeyAndLabel(DateTime dt, String groupBy) {
  final local = dt.toLocal();
  if (groupBy == 'week') {
    final k = weekKeyOf(local);
    return (key: k, label: weekRangeLabelFromKey(k));
  }
  if (groupBy == 'year') {
    final y = local.year.toString();
    return (key: y, label: y);
  }
  if (groupBy == 'day') {
    final k =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    return (key: k, label: DateFormat('dd MMM yy').format(local));
  }
  final k = monthKeyOf(local);
  return (key: k, label: DateFormat('MMM yyyy').format(local));
}

List<PeriodMatrixBucket> buildPeriodMatrix({
  required List<Customer> customers,
  required List<LedgerEntry> entries,
  required PartyType partyType,
  required String groupBy,
  String customerIdFilter = 'all',
  String search = '',
  bool unpaidOnly = false,
}) {
  final partyById = {for (final c in customers) c.id: c};
  final map = <String, ({String label, int credit, int paid, List<LedgerEntry> items})>{};

  for (final e in entries) {
    final p = partyById[e.customerId];
    if (p == null || p.partyType != partyType) continue;
    if (customerIdFilter != 'all' && e.customerId != customerIdFilter) continue;
    final kl = periodKeyAndLabel(e.createdAt, groupBy);
    final prev = map[kl.key];
    final addCredit = e.isCredit ? e.amountPaise : 0;
    final addPaid = e.isCredit ? 0 : e.amountPaise;
    if (prev == null) {
      map[kl.key] = (
        label: kl.label,
        credit: addCredit,
        paid: addPaid,
        items: [e],
      );
    } else {
      map[kl.key] = (
        label: prev.label,
        credit: prev.credit + addCredit,
        paid: prev.paid + addPaid,
        items: [...prev.items, e],
      );
    }
  }

  final q = search.trim().toLowerCase();
  final rows = map.entries
      .map(
        (kv) => PeriodMatrixBucket(
          key: kv.key,
          label: kv.value.label,
          creditPaise: kv.value.credit,
          paidPaise: kv.value.paid,
          entries: kv.value.items,
        ),
      )
      .where((b) {
        if (unpaidOnly && b.netPaise <= 0) return false;
        if (q.isNotEmpty &&
            !b.label.toLowerCase().contains(q) &&
            !b.key.toLowerCase().contains(q)) {
          return false;
        }
        return true;
      })
      .toList()
    ..sort((a, b) => b.key.compareTo(a.key)); // Newest first

  return rows;
}

class PivotCell {
  int creditPaise = 0;
  int paidPaise = 0;
  int fifoUnpaidPaise = 0;
  int count = 0;

  int get netPaise => creditPaise - paidPaise;
}

class PivotRow {
  final Customer party;
  final int totalNetPaise;
  final Map<String, PivotCell> cells;

  const PivotRow({
    required this.party,
    required this.totalNetPaise,
    required this.cells,
  });
}

class PivotMatrixData {
  final List<String> years;
  final List<String> columns;
  final List<PivotRow> rows;

  const PivotMatrixData({
    required this.years,
    required this.columns,
    required this.rows,
  });
}

PivotMatrixData buildPartyPivotMatrix({
  required List<Customer> customers,
  required List<LedgerEntry> entries,
  required PartyType partyType,
  required String colMode, // 'month' | 'week'
  String yearFilter = 'all',
  String search = '',
  bool dueOnly = false,
}) {
  final partyList = customers.where((c) => c.partyType == partyType).toList();
  final partyIds = {for (final c in partyList) c.id};
  final isWeekCols = colMode == 'week';

  final yearsSet = <String>{};
  final colsSet = <String>{};

  for (final e in entries) {
    if (!partyIds.contains(e.customerId)) continue;
    final d = e.createdAt.toLocal();
    final y = d.year.toString();
    yearsSet.add(y);
    if (yearFilter == 'all' || yearFilter == y) {
      colsSet.add(isWeekCols ? weekKeyOf(d) : monthKeyOf(d));
    }
  }

  final years = yearsSet.toList()..sort((a, b) => b.compareTo(a));
  final columns = colsSet.toList()..sort((a, b) => b.compareTo(a)); // Newest first
  final q = search.trim().toLowerCase();

  final rows = <PivotRow>[];
  for (final c in partyList) {
    if (q.isNotEmpty &&
        !c.name.toLowerCase().contains(q) &&
        !c.phone.toLowerCase().contains(q)) {
      continue;
    }
    final st = computeCustomerSummary(c, entries);
    if (dueOnly && st.netPaise <= 0) continue;

    final cells = {for (final col in columns) col: PivotCell()};
    final fifo = computeFifoCreditDetails(c.id, entries);
    for (final alloc in fifo.credits) {
      final d = alloc.entry.createdAt.toLocal();
      final ck = isWeekCols ? weekKeyOf(d) : monthKeyOf(d);
      final cell = cells[ck];
      if (cell != null) cell.fifoUnpaidPaise += alloc.unpaidPaise;
    }

    for (final e in st.entries) {
      final d = e.createdAt.toLocal();
      final ck = isWeekCols ? weekKeyOf(d) : monthKeyOf(d);
      final cell = cells[ck];
      if (cell == null) continue;
      cell.count++;
      if (e.isCredit) {
        cell.creditPaise += e.amountPaise;
      } else {
        cell.paidPaise += e.amountPaise;
      }
    }

    rows.add(
      PivotRow(
        party: c,
        totalNetPaise: st.netPaise,
        cells: cells,
      ),
    );
  }

  return PivotMatrixData(years: years, columns: columns, rows: rows);
}

// =========================================================================
// Paper Slip & Voice Quick-Fill Parsers
// =========================================================================
ParsedPaperSlip parsePaperSlipText(String raw) {
  final lines = raw
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty);
  final items = <ParsedSlipItem>[];
  double? writtenTotal;
  final lineRegex = RegExp(r'^(.*?)\s*(?:₹|rs\.?)?\s*(\d+(?:\.\d{1,2})?)\s*$',
      caseSensitive: false);
  final totalRegex = RegExp(r'^(total|sum|grand\s*total|bill\s*total)$',
      caseSensitive: false);

  for (final line in lines) {
    final m = lineRegex.firstMatch(line);
    if (m == null) continue;
    final label = (m.group(1) ?? '').replaceAll(RegExp(r'[-:–]+$'), '').trim();
    final val = double.tryParse(m.group(2) ?? '');
    if (label.isEmpty || val == null) continue;
    if (totalRegex.hasMatch(label)) {
      writtenTotal = val;
    } else {
      final pretty =
          label[0].toUpperCase() + (label.length > 1 ? label.substring(1) : '');
      items.add(ParsedSlipItem(name: pretty, amount: val));
    }
  }

  final computedTotal = items.fold<double>(0, (s, item) => s + item.amount);
  final diff = writtenTotal != null
      ? double.parse((writtenTotal - computedTotal).toStringAsFixed(2))
      : 0.0;
  return ParsedPaperSlip(
    items: items,
    computedTotal: computedTotal,
    writtenTotal: writtenTotal,
    diff: diff,
  );
}

({String? customerId, double? amount, String itemDetails}) parseVoiceTranscript(
  String text,
  List<Customer> parties,
) {
  final lower = text.toLowerCase();
  String? matchedId;
  for (final c in parties) {
    final first = c.name.trim().toLowerCase().split(RegExp(r'\s+')).first;
    if (first.length >= 3 && lower.contains(first)) {
      matchedId = c.id;
      break;
    }
  }

  final nums = RegExp(r'\b(\d+(?:\.\d{1,2})?)\b')
      .allMatches(text)
      .map((m) => double.tryParse(m.group(1) ?? ''))
      .whereType<double>()
      .toList();
  final total = nums.isNotEmpty ? nums.reduce((a, b) => a + b) : null;

  final cleaned = text
      .replaceAll(RegExp(r'\b(rs|rupees|for|of)\b', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'\b\d+(?:\.\d{1,2})?\b'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  return (customerId: matchedId, amount: total, itemDetails: cleaned);
}

// =========================================================================
// UPI & WhatsApp Builders
// =========================================================================
String buildUpiUri({
  required String upiId,
  required String shopName,
  int amountPaise = 0,
  String note = '',
}) {
  final cleanUpi = upiId.trim();
  if (cleanUpi.isEmpty) return '';
  final cleanName = shopName.trim().isEmpty ? 'Merchant' : shopName.trim();
  final buf = StringBuffer(
    'upi://pay?pa=${Uri.encodeComponent(cleanUpi)}&pn=${Uri.encodeComponent(cleanName)}',
  );
  if (amountPaise > 0) {
    buf.write('&am=${(amountPaise / 100.0).toStringAsFixed(2)}');
  }
  buf.write('&cu=INR');
  if (note.trim().isNotEmpty) {
    buf.write('&tn=${Uri.encodeComponent(note.trim())}');
  }
  return buf.toString();
}

String? formatWhatsAppDigits(String? raw, {String defaultCountryCode = '91'}) {
  final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10 || digits.length > 15) return null;
  if (digits.length == 10) return '$defaultCountryCode$digits';
  return digits;
}

String buildWhatsAppUrl({
  String? phone,
  required String message,
}) {
  final digits = formatWhatsAppDigits(phone);
  final encoded = Uri.encodeComponent(message);
  if (digits != null) {
    return 'https://wa.me/$digits?text=$encoded';
  }
  return 'https://wa.me/?text=$encoded';
}

String buildReminderMessage({
  required ShopProfile shop,
  required Customer customer,
  required int pendingPaise,
  AppLang lang = AppLang.en,
}) {
  final s = AppStrings.of(lang);
  final buf = StringBuffer();
  final greeting = switch (lang) {
    AppLang.ml => 'നമസ്കാരം ${customer.name},',
    AppLang.ta => 'வணக்கம் ${customer.name},',
    AppLang.hi => 'नमस्ते ${customer.name} जी,',
    AppLang.en => 'Hello ${customer.name},',
  };
  buf.writeln(greeting);
  buf.writeln();
  final phonePart =
      shop.phone.trim().isNotEmpty ? ' (${shop.phone.trim()})' : '';
  if (customer.isVendor) {
    final intro = switch (lang) {
      AppLang.ml => '*${shop.shopName}*$phonePart-ൽ നിന്നുള്ള കണക്ക് വിവരങ്ങൾ:',
      AppLang.ta => '*${shop.shopName}*$phonePart கணக்கு விவரம்:',
      AppLang.hi => '*${shop.shopName}*$phonePart से खाते का विवरण:',
      AppLang.en => 'Ledger summary from *${shop.shopName}*$phonePart.',
    };
    final bal = switch (lang) {
      AppLang.ml => 'നൽകാനുള്ള ബാക്കി തുക: *${formatPaise(pendingPaise)}*.',
      AppLang.ta => 'செலுத்த வேண்டிய நிலுவை: *${formatPaise(pendingPaise)}*.',
      AppLang.hi => 'देना बाकी राशि: *${formatPaise(pendingPaise)}*।',
      AppLang.en => 'Current pending payable balance: *${formatPaise(pendingPaise)}*.',
    };
    buf.writeln(intro);
    buf.writeln(bal);
    buf.writeln();
    buf.write('— ${s.appName}');
    return buf.toString();
  }
  final intro = switch (lang) {
    AppLang.ml => '*${shop.shopName}*$phonePart-ൽ നിന്നുള്ള ഓർമ്മപ്പെടുത്തൽ:',
    AppLang.ta => '*${shop.shopName}*$phonePart நினைவூட்டல்:',
    AppLang.hi => '*${shop.shopName}*$phonePart से भुगतान रिमाइंडर:',
    AppLang.en => 'Friendly reminder from *${shop.shopName}*$phonePart.',
  };
  final bal = switch (lang) {
    AppLang.ml => 'നിങ്ങളുടെ ബാക്കി തുക: *${formatPaise(pendingPaise)}*.',
    AppLang.ta => 'உங்கள் நிலுவைத் தொகை: *${formatPaise(pendingPaise)}*.',
    AppLang.hi => 'आपकी बकाया राशि: *${formatPaise(pendingPaise)}*।',
    AppLang.en => 'Your pending ledger balance is *${formatPaise(pendingPaise)}*.',
  };
  buf.writeln(intro);
  buf.writeln(bal);
  if (shop.upiId.trim().isNotEmpty) {
    buf.writeln('UPI ID: ${shop.upiId.trim()}');
    if (pendingPaise > 0) {
      final uri = buildUpiUri(
        upiId: shop.upiId,
        shopName: shop.shopName,
        amountPaise: pendingPaise,
        note: 'Ledger payment',
      );
      final payLabel = switch (lang) {
        AppLang.ml => 'UPI വഴി അടയ്ക്കുക',
        AppLang.ta => 'UPI மூலம் செலுத்த',
        AppLang.hi => 'UPI से भुगतान करें',
        AppLang.en => 'Pay via UPI',
      };
      buf.writeln('$payLabel: $uri');
    }
  }
  buf.writeln();
  final thanks = switch (lang) {
    AppLang.ml => 'നന്ദി!',
    AppLang.ta => 'நன்றி!',
    AppLang.hi => 'धन्यवाद!',
    AppLang.en => 'Thank you for your business!',
  };
  buf.writeln(thanks);
  buf.write('— ${s.appName}');
  return buf.toString();
}

String buildInvoiceShareText({
  required ShopProfile shop,
  required StatementData invoice,
  AppLang lang = AppLang.en,
}) {
  final s = AppStrings.of(lang);
  final vend = invoice.party.isVendor;
  final lines = <String>[
    '*${shop.shopName}*',
    if (shop.phone.trim().isNotEmpty) '${s.phoneReq.replaceAll(' *', '')}: ${shop.phone.trim()}',
    '${vend ? s.supplierVendorCaps : s.billedToCaps} — ${invoice.periodLabel}',
    '${invoice.party.name}${invoice.party.phone.trim().isNotEmpty ? ' (${invoice.party.phone.trim()})' : ''}',
    '--------------------------------',
    if (!invoice.isFifoUnpaidView)
      '${s.openingBalanceCaps}: ${formatPaise(invoice.openingPaise, signed: true)}'
    else
      '${s.unpaidBillsCaps} (FIFO):',
  ];

  if (invoice.entries.isEmpty) {
    lines.add(s.noMatchingEntries);
  } else {
    final df = DateFormat('dd MMM');
    for (final e in invoice.entries) {
      final tag = invoice.isFifoUnpaidView
          ? s.unpaidBillsCaps
          : (vend
              ? (e.isCredit ? s.stockBillTag : s.paidTag)
              : (e.isCredit ? s.creditTag : s.paymentTag));
      final desc = e.itemDetails.trim().isNotEmpty
          ? e.itemDetails.trim()
          : (e.isCredit ? s.creditGivenTag : s.paymentReceivedTag);
      lines.add(
        '${df.format(e.createdAt.toLocal())} • $tag: ${formatPaise(e.amountPaise)} ($desc)',
      );
    }
  }

  lines.add('--------------------------------');
  if (!invoice.isFifoUnpaidView) {
    lines.add(
        '${vend ? s.stockBillsCaps : s.creditGivenCaps}: ${formatPaise(invoice.creditTotalPaise)}');
    lines.add('${s.paymentsCaps}: ${formatPaise(invoice.paidTotalPaise)}');
  }
  lines.add(
      '*${vend ? s.closingPayableCaps : s.closingDueCaps}: ${formatPaise(invoice.closingPaise)}*');

  if (!vend && invoice.closingPaise > 0 && shop.upiId.trim().isNotEmpty) {
    lines.add('');
    lines.add('UPI ID: ${shop.upiId.trim()}');
    lines.add(
      'UPI: ${buildUpiUri(upiId: shop.upiId, shopName: shop.shopName, amountPaise: invoice.closingPaise, note: '${invoice.periodLabel} Bill')}',
    );
  }
  lines.add('');
  lines.add('— ${s.appName}');
  return lines.join('\n');
}
