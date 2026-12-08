import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';
import '../state/ledger_providers.dart';
import '../utils/ledger_utils.dart';
import '../utils/ui_helpers.dart';

class MonthlyInvoiceView extends ConsumerStatefulWidget {
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;
  final String? initialCustomerId;

  const MonthlyInvoiceView({
    super.key,
    required this.shop,
    required this.customers,
    required this.entries,
    this.initialCustomerId,
  });

  @override
  ConsumerState<MonthlyInvoiceView> createState() => _MonthlyInvoiceViewState();
}

class _MonthlyInvoiceViewState extends ConsumerState<MonthlyInvoiceView> {
  late String _selectedCustomerId;
  late String _selectedMonthKey;
  StatementMode _mode = StatementMode.calendarMonth;
  DateTime _cutoffDate = DateTime.now();
  final GlobalKey _invoiceCardKey = GlobalKey();
  bool _exportingImage = false;
  bool _useLocalLang = true;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.initialCustomerId ??
        (widget.customers.isNotEmpty ? widget.customers.first.id : '');
    _selectedMonthKey = monthKeyOf(DateTime.now());
  }

  @override
  void didUpdateWidget(covariant MonthlyInvoiceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.customers.isNotEmpty &&
        !widget.customers.any((c) => c.id == _selectedCustomerId)) {
      _selectedCustomerId = widget.customers.first.id;
    }
  }

  Future<void> _shareInvoiceImage(Customer customer, String shareText, String label) async {
    if (_exportingImage) return;
    setState(() => _exportingImage = true);
    try {
      final boundary = _invoiceCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final dir = await getTemporaryDirectory();
          final file = File(
            '${dir.path}/pattubook_${customer.name.replaceAll(RegExp(r'\W+'), '_')}.png',
          );
          await file.writeAsBytes(byteData.buffer.asUint8List());
          await Share.shareXFiles(
            [XFile(file.path)],
            text: shareText,
            subject: '${widget.shop.shopName} Statement - $label',
          );
          return;
        }
      }
      await Share.share(shareText);
    } catch (e) {
      if (mounted) showAppToast(context, 'Could not export image: $e');
    } finally {
      if (mounted) setState(() => _exportingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (widget.customers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Add a customer or vendor first to generate Statements & UPI QR codes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
          ),
        ),
      );
    }

    final customer = widget.customers.firstWhere(
      (c) => c.id == _selectedCustomerId,
      orElse: () => widget.customers.first,
    );
    final vend = customer.isVendor;
    final months = availableInvoiceMonths(widget.entries);
    if (!months.contains(_selectedMonthKey)) {
      _selectedMonthKey = months.first;
    }

    final invoice = computeStatementData(
      party: customer,
      allEntries: widget.entries,
      mode: _mode,
      monthKey: _selectedMonthKey,
      cutoffDate: _cutoffDate,
    );
    final appLang = ref.watch(languageProvider);
    final s = AppStrings.of(appLang);
    final shareLang =
        (appLang != AppLang.en && _useLocalLang) ? appLang : AppLang.en;
    final duePaise = invoice.closingPaise > 0 ? invoice.closingPaise : 0;
    final upiUri = buildUpiUri(
      upiId: widget.shop.upiId,
      shopName: widget.shop.shopName,
      amountPaise: duePaise,
      note: '${invoice.periodLabel} Bill',
    );
    final shareText = buildInvoiceShareText(
      shop: widget.shop,
      invoice: invoice,
      lang: shareLang,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 108),
      children: [
        Text(
          s.invoiceAndQrTitle,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          s.invoiceSub,
          style: TextStyle(fontSize: 12, color: colors.textMuted),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<StatementMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: StatementMode.calendarMonth,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.modeMonth,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                  ButtonSegment(
                    value: StatementMode.dueCycle,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.modeDueCycle,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                  ButtonSegment(
                    value: StatementMode.fifoUnpaid,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.modeFifoUnpaid,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) setState(() => _mode = sel.first);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: customer.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Customer / Vendor',
                        filled: true,
                        fillColor: colors.inputFill,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: widget.customers
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                '${c.name}${c.isVendor ? ' (Vendor)' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCustomerId = v);
                      },
                    ),
                  ),
                  if (_mode == StatementMode.calendarMonth) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedMonthKey,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Month',
                          filled: true,
                          fillColor: colors.inputFill,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: months
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  formatMonthLabel(m),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedMonthKey = v);
                        },
                      ),
                    ),
                  ] else if (_mode == StatementMode.dueCycle) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _cutoffDate,
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 30)),
                          );
                          if (picked != null) {
                            setState(() => _cutoffDate = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Cut-off Date',
                            filled: true,
                            fillColor: colors.inputFill,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            DateFormat('dd MMM yyyy').format(_cutoffDate),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (appLang != AppLang.en) ...[
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${s.messageLangLabel}: ${appLang.nativeName}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                    ButtonSegment(
                      value: false,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.englishOption,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                  selected: {_useLocalLang},
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      setState(() => _useLocalLang = sel.first);
                    }
                  },
                ),
              ],
              if (_mode == StatementMode.dueCycle &&
                  customer.dueType == DueScheduleType.monthlyDay) ...[
                const SizedBox(height: 8),
                Text(
                  'Uses ${customer.name}\'s ${ordinalDay(customer.dueDay)} due cycle up to selected cut-off date.',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.emeraldText,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        RepaintBoundary(
          key: _invoiceCardKey,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.shop.shopName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ph: ${widget.shop.phone.isNotEmpty ? widget.shop.phone : '—'} • UPI: ${widget.shop.upiId.isNotEmpty ? widget.shop.upiId : 'Not set'}',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: vend ? colors.indigoBg : colors.emeraldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color:
                              vend ? colors.indigoBorder : colors.emeraldBorder,
                        ),
                      ),
                      child: Text(
                        invoice.periodLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: vend ? colors.indigoText : colors.emeraldText,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 22, color: colors.divider),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vend ? 'SUPPLIER / VENDOR' : 'BILLED TO',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            customer.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          if (customer.phone.isNotEmpty)
                            Text(
                              customer.phone,
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          invoice.isFifoUnpaidView
                              ? 'MODE'
                              : 'OPENING BALANCE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          invoice.isFifoUnpaidView
                              ? 'Oldest Unpaid First'
                              : formatPaise(invoice.openingPaise, signed: true),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: invoice.entries.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No pending items in ${invoice.periodLabel}.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < invoice.entries.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: colors.divider),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            invoice.entries[i].itemDetails,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${formatShortDate(invoice.entries[i].createdAt)} • ${invoice.isFifoUnpaidView ? 'Unpaid (FIFO)' : (vend ? (invoice.entries[i].isCredit ? 'Stock Bill' : 'Paid') : (invoice.entries[i].isCredit ? 'Purchase' : 'Payment'))}${invoice.entries[i].qtyNote.isNotEmpty ? ' • ${invoice.entries[i].qtyNote}' : ''}',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${invoice.entries[i].isCredit ? '+' : '-'}${formatPaise(invoice.entries[i].amountPaise)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: invoice.entries[i].isCredit
                                            ? AppPalette.amber600
                                            : AppPalette.emerald600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.cardAlt,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          label: invoice.isFifoUnpaidView
                              ? 'UNPAID BILLS'
                              : (vend ? 'STOCK BILLS' : 'PURCHASES'),
                          value: formatPaise(invoice.creditTotalPaise),
                          color: AppPalette.amber600,
                        ),
                      ),
                      Expanded(
                        child: _SummaryMetric(
                          label: invoice.isFifoUnpaidView ? 'EXCESS ADV' : 'PAID',
                          value: formatPaise(invoice.paidTotalPaise),
                          color: AppPalette.emerald600,
                        ),
                      ),
                      Expanded(
                        child: _SummaryMetric(
                          label: vend ? 'CLOSING PAYABLE' : 'CLOSING DUE',
                          value: formatPaise(invoice.closingPaise),
                          color: invoice.closingPaise > 0
                              ? (vend
                                  ? AppPalette.amber600
                                  : AppPalette.emerald600)
                              : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!vend) ...[
                  const SizedBox(height: 16),
                  if (upiUri.isNotEmpty) ...[
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppPalette.slate200),
                            ),
                            child: QrImageView(
                              data: upiUri,
                              version: QrVersions.auto,
                              size: 168,
                              backgroundColor: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            duePaise > 0
                                ? 'Scan & Pay ${formatPaise(duePaise)} via UPI'
                                : 'Scan to Pay via UPI',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.shop.upiId} • GPay / PhonePe / Paytm',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.amberBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.amberBorder),
                      ),
                      child: Text(
                        'Set your Merchant UPI ID in Settings to embed a scannable Pay QR on invoices.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.amberText,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.emerald600,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  final url = Uri.parse(
                    buildWhatsAppUrl(
                      phone: customer.phone,
                      message: shareText,
                    ),
                  );
                  final ok = await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!ok && mounted) {
                    await Share.share(shareText);
                  }
                },
                icon: const Icon(Icons.chat_rounded, size: 17),
                label: Text(
                  s.whatsappBtn,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _exportingImage
                    ? null
                    : () => _shareInvoiceImage(
                        customer, shareText, invoice.periodLabel),
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: Text(
                  _exportingImage ? s.pleaseWait : s.shareImageBtn,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: shareText));
                  if (mounted) showAppToast(context, 'Statement copied!');
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(s.copyTextBtn),
              ),
            ),
            if (!vend && upiUri.isNotEmpty && duePaise > 0)
              Expanded(
                child: TextButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(upiUri);
                    final launched = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!launched && mounted) {
                      showAppToast(context, 'No UPI app found on device.');
                    }
                  },
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                  label: Text(s.openUpiAppBtn),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class CustomerInvoiceScreen extends StatelessWidget {
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;
  final String customerId;

  const CustomerInvoiceScreen({
    super.key,
    required this.shop,
    required this.customers,
    required this.entries,
    required this.customerId,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.card,
        title: const Text(
          'Statement & UPI QR',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: MonthlyInvoiceView(
        shop: shop,
        customers: customers,
        entries: entries,
        initialCustomerId: customerId,
      ),
    );
  }
}
