import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';
import '../state/ledger_providers.dart';
import '../utils/ledger_utils.dart';
import '../utils/ui_helpers.dart';
import 'invoice_view.dart';
import 'modals.dart';

class CustomerLedgerScreen extends ConsumerStatefulWidget {
  final String customerId;

  const CustomerLedgerScreen({
    super.key,
    required this.customerId,
  });

  @override
  ConsumerState<CustomerLedgerScreen> createState() =>
      _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends ConsumerState<CustomerLedgerScreen> {
  PeriodKind _period = PeriodKind.weekly;

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(ledgerProvider);
    final lang = ref.watch(languageProvider);
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final customer = ledger.customers
        .where((c) => c.id == widget.customerId)
        .cast<Customer?>()
        .firstWhere((c) => c != null, orElse: () => null);

    if (customer == null) {
      return Scaffold(
        backgroundColor: colors.bg,
        appBar: AppBar(title: const Text('Ledger')),
        body: const Center(child: Text('Customer / Vendor not found.')),
      );
    }

    final vend = customer.isVendor;
    final summary = computeCustomerSummary(customer, ledger.entries);
    final due = computeDueStatus(customer, summary, ledger.entries);
    final net = summary.netPaise;
    final periodTotals =
        _period == PeriodKind.weekly ? summary.week : summary.month;

    final netLabel = vend
        ? (net > 0
            ? 'YOU OWE VENDOR (TO PAY)'
            : (net < 0 ? 'ADVANCE PAID TO VENDOR' : 'SETTLED UP'))
        : (net > 0
            ? 'YOU WILL GET (TO RECEIVE)'
            : (net < 0 ? 'ADVANCE BALANCE' : 'SETTLED UP'));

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
                colors: vend
                    ? const [AppPalette.indigo700, Color(0xFF312E81)]
                    : const [AppPalette.emerald600, AppPalette.teal700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _HeaderChipButton(
                      label: '← Back',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    _HeaderChipButton(
                      label: 'Edit',
                      onTap: () => showCustomerFormSheet(
                        context: context,
                        ref: ref,
                        existing: customer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeaderChipButton(
                      label: vend ? 'Statement' : 'Invoice + QR',
                      icon: vend
                          ? Icons.receipt_long_rounded
                          : Icons.qr_code_2_rounded,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CustomerInvoiceScreen(
                              shop: ledger.shop,
                              customers: ledger.customers,
                              entries: ledger.entries,
                              customerId: customer.id,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initialsOf(customer.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  customer.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  vend ? 'VENDOR' : 'CUSTOMER',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${customer.phone.isNotEmpty ? customer.phone : 'No phone saved'}${customer.note.isNotEmpty ? ' • ${customer.note}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.86),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppPalette.slate900.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(0.18)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              netLabel,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatPaise(net.abs()),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (due != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                '${due.isOverdue ? '⚠ ' : '🕒 '}${due.label}',
                                style: TextStyle(
                                  color: due.isOverdue
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFA7F3D0),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: vend
                              ? AppPalette.indigo700
                              : AppPalette.emerald700,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => showWhatsAppReminderSheet(
                          context: context,
                          shop: ledger.shop,
                          customer: customer,
                          pendingPaise: net > 0 ? net : 0,
                          initialLang: lang,
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 16),
                        label: Text(
                          vend ? '${s.shareText} (₹0)' : s.remindFree,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              children: [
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
                            child: Text(
                              vend
                                  ? 'Vendor Breakdown'
                                  : 'Customer Breakdown',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          SegmentedButton<PeriodKind>(
                            showSelectedIcon: false,
                            style: SegmentedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            segments: [
                              ButtonSegment(
                                value: PeriodKind.weekly,
                                label: Text(
                                  weekCompactLabel(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                              ButtonSegment(
                                value: PeriodKind.monthly,
                                label: Text(
                                  monthCompactLabel(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                            selected: {_period},
                            onSelectionChanged: (sel) {
                              if (sel.isNotEmpty) {
                                setState(() => _period = sel.first);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStat(
                              label: vend ? 'STOCK BILLS' : 'PURCHASES',
                              value: formatPaise(periodTotals.creditPaise),
                              bg: colors.amberBg,
                              border: colors.amberBorder,
                              fg: colors.amberText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniStat(
                              label: 'PAID',
                              value: formatPaise(periodTotals.paidPaise),
                              bg: colors.emeraldBg,
                              border: colors.emeraldBorder,
                              fg: colors.emeraldText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniStat(
                              label: 'BALANCE CHANGE',
                              value: formatPaise(periodTotals.netPaise,
                                  signed: true),
                              bg: colors.cardAlt,
                              border: colors.border,
                              fg: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ledger Timeline (${summary.entries.length})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      'Tap entry to edit',
                      style: TextStyle(fontSize: 11, color: colors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: colors.border),
                  ),
                  child: summary.entries.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No transactions yet. Use the buttons below to record an entry.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < summary.entries.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: colors.divider),
                              _TimelineRow(
                                entry: summary.entries[i],
                                isVendor: vend,
                                onTap: () => showLedgerEntrySheet(
                                  context: context,
                                  ref: ref,
                                  customers: ledger.customers,
                                  existing: summary.entries[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).padding.bottom + 12,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.amber600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => showLedgerEntrySheet(
                  context: context,
                  ref: ref,
                  customers: ledger.customers,
                  initialType: LedgerEntryType.credit,
                  initialCustomerId: customer.id,
                ),
                child: Text(
                  vend ? '+ Stock Bill' : '+ Credit / Purchase',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.emerald600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => showLedgerEntrySheet(
                  context: context,
                  ref: ref,
                  customers: ledger.customers,
                  initialType: LedgerEntryType.payment,
                  initialCustomerId: customer.id,
                ),
                child: Text(
                  vend ? '+ Paid Vendor' : '+ Got Payment',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderChipButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const _HeaderChipButton({
    required this.label,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: AppPalette.slate900.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color border;
  final Color fg;

  const _MiniStat({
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          const SizedBox(height: 3),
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

class _TimelineRow extends StatelessWidget {
  final LedgerEntry entry;
  final bool isVendor;
  final VoidCallback onTap;

  const _TimelineRow({
    required this.entry,
    required this.isVendor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isCredit = entry.isCredit;
    final s = AppStrings.of(ProviderScope.containerOf(context).read(languageProvider));
    final tag = isVendor
        ? (isCredit
            ? s.stockBillTag
            : '${s.paidTag} • ${entry.paymentMode.isNotEmpty ? entry.paymentMode : 'Cash'}')
        : (isCredit
            ? s.creditGivenTag
            : '${s.paymentTag} • ${entry.paymentMode.isNotEmpty ? entry.paymentMode : 'Cash'}');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCredit ? colors.amberBg : colors.emeraldBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isCredit ? colors.amberBorder : colors.emeraldBorder,
                ),
              ),
              child: Icon(
                isCredit
                    ? (isVendor
                        ? Icons.inventory_2_outlined
                        : Icons.shopping_cart_outlined)
                    : Icons.check_circle_outline_rounded,
                size: 18,
                color: isCredit ? colors.amberText : colors.emeraldText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.itemDetails,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$tag${entry.qtyNote.isNotEmpty ? ' • ${entry.qtyNote}' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatLedgerDateTime(entry.createdAt)}${entry.billPhotoBase64.isNotEmpty ? ' • 📷 Slip attached' : ''}',
                    style: TextStyle(fontSize: 11, color: colors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isCredit ? '+' : '-'}${formatPaise(entry.amountPaise)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color:
                        isCredit ? AppPalette.amber600 : AppPalette.emerald600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isVendor
                      ? (isCredit ? 'BILL' : 'PAID')
                      : (isCredit ? 'CREDIT' : 'RECEIVED'),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
