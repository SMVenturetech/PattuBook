import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_models.dart';
import '../state/ledger_providers.dart';
import '../utils/ledger_utils.dart';
import '../utils/ui_helpers.dart';
import 'customer_ledger_screen.dart';
import 'invoice_view.dart';

class MatrixScreen extends ConsumerStatefulWidget {
  final PartyType initialPartyType;
  final PeriodKind initialPeriod;

  const MatrixScreen({
    super.key,
    this.initialPartyType = PartyType.customer,
    this.initialPeriod = PeriodKind.weekly,
  });

  @override
  ConsumerState<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends ConsumerState<MatrixScreen> {
  late PartyType _partyType;
  late String _groupBy; // 'week' | 'month' | 'year' | 'day'
  String _customerFilterId = 'all';
  String _periodSearch = '';
  bool _periodUnpaidOnly = false;

  late String _pivotColMode; // 'month' | 'week'
  String _pivotYear = 'all';
  String _pivotMetric = 'fifo'; // 'fifo' | 'net' | 'credit'
  String _pivotSearch = '';
  bool _pivotDueOnly = false;

  @override
  void initState() {
    super.initState();
    _partyType = widget.initialPartyType;
    final isWeekly = widget.initialPeriod == PeriodKind.weekly;
    _groupBy = isWeekly ? 'week' : 'month';
    _pivotColMode = isWeekly ? 'week' : 'month';
  }

  void _openPeriodBreakdown(
    PeriodMatrixBucket bucket,
    List<Customer> allParties,
  ) {
    final partyMap = {for (final c in allParties) c.id: c};
    final byParty = <String, List<LedgerEntry>>{};
    for (final e in bucket.entries) {
      byParty.putIfAbsent(e.customerId, () => []).add(e);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = AppColors.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            MediaQuery.of(ctx).padding.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${bucket.label} — Breakdown',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: byParty.entries.map((kv) {
                    final party = partyMap[kv.key];
                    final vend = party?.isVendor ?? false;
                    int cr = 0;
                    int pd = 0;
                    for (final e in kv.value) {
                      if (e.isCredit) {
                        cr += e.amountPaise;
                      } else {
                        pd += e.amountPaise;
                      }
                    }
                    final net = cr - pd;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.cardAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      party?.name ?? 'Party',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${vend ? 'Bills' : 'Credit'} ${formatPaise(cr)} • Paid ${formatPaise(pd)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    net > 0
                                        ? '${formatPaise(net)} ${vend ? 'to pay' : 'unpaid'}'
                                        : (net < 0
                                            ? '${formatPaise(net.abs())} adv'
                                            : '✓ Paid'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: net > 0
                                          ? AppPalette.amber600
                                          : AppPalette.emerald600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (party != null)
                                    InkWell(
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                CustomerLedgerScreen(
                                              customerId: party.id,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        'Open Ledger →',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: colors.emeraldText,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Divider(height: 16, color: colors.divider),
                          for (final e in kv.value)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${formatShortDate(e.createdAt)} • ${e.itemDetails}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${e.isCredit ? '+' : '-'}${formatPaise(e.amountPaise)}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: e.isCredit
                                          ? AppPalette.amber600
                                          : AppPalette.emerald600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCellDetail(
    LedgerState ledger,
    Customer party,
    String colKey,
    PivotCell cell,
  ) {
    final isWeek = colKey.startsWith('W:');
    final title =
        isWeek ? weekRangeLabelFromKey(colKey) : formatMonthLabel(colKey);
    final cellEntries = ledger.entries.where((e) {
      if (e.customerId != party.id) return false;
      final d = e.createdAt.toLocal();
      return (isWeek ? weekKeyOf(d) : monthKeyOf(d)) == colKey;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = AppColors.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            MediaQuery.of(ctx).padding.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${party.name} • $title',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _CellStat(
                      label: party.isVendor ? 'BILLS' : 'CREDIT',
                      value: formatPaise(cell.creditPaise),
                      bg: colors.amberBg,
                      border: colors.amberBorder,
                      fg: colors.amberText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CellStat(
                      label: 'PAID',
                      value: formatPaise(cell.paidPaise),
                      bg: colors.emeraldBg,
                      border: colors.emeraldBorder,
                      fg: colors.emeraldText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CellStat(
                      label: 'FIFO UNPAID',
                      value: formatPaise(cell.fifoUnpaidPaise),
                      bg: colors.cardAlt,
                      border: colors.border,
                      fg: cell.fifoUnpaidPaise > 0
                          ? AppPalette.amber600
                          : AppPalette.emerald600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.cardAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Period Net: ${formatPaise(cell.netPaise, signed: true)} • FIFO Remaining: ${cell.fifoUnpaidPaise == 0 ? '✓ Cleared' : formatPaise(cell.fifoUnpaidPaise)}',
                  style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (int i = 0; i < cellEntries.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.divider),
                      ListTile(
                        dense: true,
                        title: Text(
                          cellEntries[i].itemDetails,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${formatLedgerDateTime(cellEntries[i].createdAt)}${cellEntries[i].qtyNote.isNotEmpty ? ' • ${cellEntries[i].qtyNote}' : ''}',
                          style: TextStyle(fontSize: 10.5, color: colors.textMuted),
                        ),
                        trailing: Text(
                          '${cellEntries[i].isCredit ? '+' : '-'}${formatPaise(cellEntries[i].amountPaise)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: cellEntries[i].isCredit
                                ? AppPalette.amber600
                                : AppPalette.emerald600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CustomerLedgerScreen(customerId: party.id),
                          ),
                        );
                      },
                      child: const Text('Open Ledger'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppPalette.emerald600,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CustomerInvoiceScreen(
                              shop: ledger.shop,
                              customers: ledger.customers,
                              entries: ledger.entries,
                              customerId: party.id,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        party.isVendor ? 'Statement' : 'Invoice + QR',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(ledgerProvider);
    final colors = AppColors.of(context);
    final isVend = _partyType == PartyType.vendor;
    final partyList =
        ledger.customers.where((c) => c.partyType == _partyType).toList();

    final periodRows = buildPeriodMatrix(
      customers: ledger.customers,
      entries: ledger.entries,
      partyType: _partyType,
      groupBy: _groupBy,
      customerIdFilter: _customerFilterId,
      search: _periodSearch,
      unpaidOnly: _periodUnpaidOnly,
    );

    final pivot = buildPartyPivotMatrix(
      customers: ledger.customers,
      entries: ledger.entries,
      partyType: _partyType,
      colMode: _pivotColMode,
      yearFilter: _pivotYear,
      search: _pivotSearch,
      dueOnly: _pivotDueOnly,
    );

    return Scaffold(
      backgroundColor: colors.bg,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 12,
              18,
              20,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isVend
                    ? const [AppPalette.indigo700, Color(0xFF312E81)]
                    : const [AppPalette.emerald600, AppPalette.teal700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppPalette.slate900.withOpacity(0.32),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.white.withOpacity(0.22)),
                        ),
                        child: const Text(
                          '← Back',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'ALL-TIME HISTORY',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.88),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Historical Ledger Matrix',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Separate history for Customers (Receivable) & Vendors (Payable)',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                SegmentedButton<PartyType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: PartyType.customer,
                      label: Text('Customers (Receivable)',
                          style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: PartyType.vendor,
                      label: Text('Vendors (Payable)',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {_partyType},
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      setState(() {
                        _partyType = sel.first;
                        _customerFilterId = 'all';
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),

                // SECTION 1: PERIOD CREDITS & RECEIVABLES
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '1. Period ${isVend ? 'Bills & Payables' : 'Credits & Receivables'}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Tap any row to inspect details',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilterChip(
                            label: const Text('Unpaid Only',
                                style: TextStyle(fontSize: 11)),
                            selected: _periodUnpaidOnly,
                            onSelected: (v) =>
                                setState(() => _periodUnpaidOnly = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _groupBy,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Group By',
                                filled: true,
                                fillColor: colors.inputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'week',
                                    child: Text('Week-wise (Sun–Sat)',
                                        overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(
                                    value: 'month', child: Text('Month-wise')),
                                DropdownMenuItem(
                                    value: 'year', child: Text('Year-wise')),
                                DropdownMenuItem(
                                    value: 'day', child: Text('Day-wise')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _groupBy = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _customerFilterId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isVend ? 'Vendor' : 'Customer',
                                filled: true,
                                fillColor: colors.inputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text(
                                      'All ${isVend ? 'Vendors' : 'Customers'}'),
                                ),
                                for (final p in partyList)
                                  DropdownMenuItem(
                                    value: p.id,
                                    child: Text(p.name,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _customerFilterId = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (v) => setState(() => _periodSearch = v),
                        decoration: InputDecoration(
                          hintText: 'Search month or year (e.g. Aug, Nov, 2026)...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          filled: true,
                          fillColor: colors.inputFill,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.border),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: periodRows.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(18),
                                child: Text(
                                  'No matching periods found.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 12, color: colors.textMuted),
                                ),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 18,
                                  headingRowHeight: 38,
                                  dataRowMinHeight: 42,
                                  dataRowMaxHeight: 46,
                                  columns: [
                                    const DataColumn(label: Text('PERIOD')),
                                    DataColumn(
                                        numeric: true,
                                        label: Text(
                                            isVend ? 'BILLS' : 'CREDIT')),
                                    DataColumn(
                                        numeric: true,
                                        label: Text(
                                            isVend ? 'PAID' : 'COLLECTED')),
                                    DataColumn(
                                        numeric: true,
                                        label: Text(
                                            isVend ? 'PAYABLE' : 'PENDING')),
                                  ],
                                  rows: periodRows.map((r) {
                                    return DataRow(
                                      onSelectChanged: (_) =>
                                          _openPeriodBreakdown(
                                              r, ledger.customers),
                                      cells: [
                                        DataCell(Text(
                                          r.label,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12),
                                        )),
                                        DataCell(Text(
                                          formatPaise(r.creditPaise),
                                          style: const TextStyle(
                                              color: AppPalette.amber600,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12),
                                        )),
                                        DataCell(Text(
                                          formatPaise(r.paidPaise),
                                          style: const TextStyle(
                                              color: AppPalette.emerald600,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12),
                                        )),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: r.netPaise > 0
                                                  ? colors.amberBg
                                                  : colors.emeraldBg,
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                            ),
                                            child: Text(
                                              r.netPaise > 0
                                                  ? '${formatPaise(r.netPaise)} ${isVend ? 'pay' : 'due'}'
                                                  : (r.netPaise < 0
                                                      ? '${formatPaise(r.netPaise.abs())} adv'
                                                      : '✓ Paid'),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: r.netPaise > 0
                                                    ? colors.amberText
                                                    : colors.emeraldText,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // SECTION 2: PARTY x PERIOD MATRIX (FIFO)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '2. ${isVend ? 'Vendor' : 'Customer'} × ${_pivotColMode == 'week' ? 'Week' : 'Month'} Matrix',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Newest first • Tap any cell',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilterChip(
                            label: const Text('Due Only',
                                style: TextStyle(fontSize: 11)),
                            selected: _pivotDueOnly,
                            onSelected: (v) =>
                                setState(() => _pivotDueOnly = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _pivotColMode,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Columns',
                                filled: true,
                                fillColor: colors.inputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'month', child: Text('Months')),
                                DropdownMenuItem(
                                    value: 'week', child: Text('Weeks')),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _pivotColMode = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _pivotYear,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Year',
                                filled: true,
                                fillColor: colors.inputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem(
                                    value: 'all', child: Text('All')),
                                for (final y in pivot.years)
                                  DropdownMenuItem(value: y, child: Text(y)),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _pivotYear = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _pivotMetric,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Show',
                                filled: true,
                                fillColor: colors.inputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem(
                                    value: 'fifo',
                                    child: Text('Unpaid (FIFO)',
                                        overflow: TextOverflow.ellipsis)),
                                const DropdownMenuItem(
                                    value: 'net', child: Text('Net (Period)')),
                                DropdownMenuItem(
                                    value: 'credit',
                                    child: Text(isVend ? 'Bills' : 'Credit')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _pivotMetric = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (v) => setState(() => _pivotSearch = v),
                        decoration: InputDecoration(
                          hintText:
                              'Filter ${isVend ? 'vendor' : 'customer'} in matrix...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          filled: true,
                          fillColor: colors.inputFill,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.border),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: pivot.rows.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(18),
                                child: Text(
                                  'No matching entries.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 12, color: colors.textMuted),
                                ),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 16,
                                  headingRowHeight: 38,
                                  dataRowMinHeight: 42,
                                  dataRowMaxHeight: 46,
                                  columns: [
                                    DataColumn(
                                        label: Text(
                                            isVend ? 'VENDOR' : 'CUSTOMER')),
                                    for (final col in pivot.columns)
                                      DataColumn(
                                        numeric: true,
                                        label: Text(shortColLabel(col)),
                                      ),
                                    const DataColumn(
                                        numeric: true, label: Text('TOTAL')),
                                  ],
                                  rows: pivot.rows.map((r) {
                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Text(
                                            r.party.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    CustomerLedgerScreen(
                                                  customerId: r.party.id,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        for (final col in pivot.columns)
                                          DataCell(
                                            _buildPivotCellWidget(
                                              colors,
                                              r.cells[col]!,
                                            ),
                                            onTap: r.cells[col]!.count == 0
                                                ? null
                                                : () => _openCellDetail(
                                                      ledger,
                                                      r.party,
                                                      col,
                                                      r.cells[col]!,
                                                    ),
                                          ),
                                        DataCell(
                                          Text(
                                            r.totalNetPaise == 0
                                                ? '₹0'
                                                : '${formatPaise(r.totalNetPaise.abs())}${r.totalNetPaise < 0 ? ' adv' : ''}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                              color: r.totalNetPaise > 0
                                                  ? (isVend
                                                      ? AppPalette.amber600
                                                      : AppPalette.emerald600)
                                                  : colors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPivotCellWidget(AppColors colors, PivotCell cell) {
    if (cell.count == 0) {
      return Text('—', style: TextStyle(color: colors.textMuted));
    }
    if (_pivotMetric == 'credit') {
      return Text(
        formatPaise(cell.creditPaise),
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      );
    }
    if (_pivotMetric == 'fifo') {
      if (cell.fifoUnpaidPaise > 0) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: colors.amberBg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: colors.amberBorder),
          ),
          child: Text(
            formatPaise(cell.fifoUnpaidPaise),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: colors.amberText,
            ),
          ),
        );
      }
      return Text(
        '✓ Paid',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: colors.textMuted,
        ),
      );
    }
    final net = cell.netPaise;
    if (net > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: colors.amberBg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          formatPaise(net),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colors.amberText,
          ),
        ),
      );
    }
    if (net < 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: colors.emeraldBg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          '-${formatPaise(net.abs())}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colors.emeraldText,
          ),
        ),
      );
    }
    return Text('✓', style: TextStyle(color: colors.textMuted));
  }
}

class _CellStat extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color border;
  final Color fg;

  const _CellStat({
    required this.label,
    required this.value,
    required this.bg,
    required this.border,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
