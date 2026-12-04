import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/ledger_models.dart';
import '../services/cloud_sync_service.dart';
import '../state/ledger_providers.dart';
import '../utils/ledger_utils.dart';
import '../utils/ui_helpers.dart';

Future<Customer?> showCustomerFormSheet({
  required BuildContext context,
  required WidgetRef ref,
  PartyType initialPartyType = PartyType.customer,
  Customer? existing,
}) async {
  var partyType = existing?.partyType ?? initialPartyType;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final noteCtrl = TextEditingController(text: existing?.note ?? '');
  var dueType = existing?.dueType ?? DueScheduleType.none;
  var dueDay = existing?.dueDay ?? 7;
  String? error;

  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final colors = AppColors.of(ctx);
        final vend = partyType == PartyType.vendor;
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        existing == null
                            ? (vend ? 'Add Vendor' : 'Add Customer')
                            : (vend ? 'Edit Vendor' : 'Edit Customer'),
                        style: TextStyle(
                          fontSize: 18,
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
                SegmentedButton<PartyType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: PartyType.customer,
                      label: Text('Customer'),
                      icon: Icon(Icons.menu_book_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: PartyType.vendor,
                      label: Text('Vendor (Supplier)'),
                      icon: Icon(Icons.local_shipping_outlined, size: 16),
                    ),
                  ],
                  selected: {partyType},
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      setSheetState(() => partyType = sel.first);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  autofocus: existing == null,
                  decoration: InputDecoration(
                    labelText: vend ? 'Vendor / Supplier Name *' : 'Customer Name *',
                    hintText:
                        vend ? 'e.g. Annapurna Wholesale' : 'e.g. Ramesh Kumar',
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone / WhatsApp Number (Optional)',
                    hintText: '10-digit mobile (optional)',
                    helperText:
                        'Used to send ₹0 bills & reminders on WhatsApp or call. Leave blank if unavailable.',
                    helperMaxLines: 2,
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Address / Note (Optional)',
                    hintText: vend
                        ? 'e.g. Rice & Dal supplier • APMC'
                        : 'e.g. Monthly khata • Temple St',
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.inputFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'SETTLEMENT / SALARY DUE DAY (OPTIONAL)',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<DueScheduleType>(
                        value: dueType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: colors.card,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: DueScheduleType.none,
                            child: Text('No fixed due day'),
                          ),
                          DropdownMenuItem(
                            value: DueScheduleType.monthlyDay,
                            child: Text('Next Month Day (e.g. 5th / 7th)'),
                          ),
                          DropdownMenuItem(
                            value: DueScheduleType.weeklyDay,
                            child: Text('Weekly Settlement Day'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() {
                              dueType = v;
                              if (v == DueScheduleType.weeklyDay && dueDay > 6) {
                                dueDay = 6;
                              } else if (v == DueScheduleType.monthlyDay &&
                                  (dueDay < 1 || dueDay > 28)) {
                                dueDay = 7;
                              }
                            });
                          }
                        },
                      ),
                      if (dueType == DueScheduleType.monthlyDay) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: dueDay.clamp(1, 28),
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Pay By Day',
                            filled: true,
                            fillColor: colors.card,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: List.generate(
                            28,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text('${ordinalDay(i + 1)} of next month'),
                            ),
                          ),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => dueDay = v);
                          },
                        ),
                      ] else if (dueType == DueScheduleType.weeklyDay) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: dueDay.clamp(0, 6),
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Settlement Day',
                            filled: true,
                            fillColor: colors.card,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: List.generate(
                            7,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text('Every ${weekdayShortNames[i]}'),
                            ),
                          ),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => dueDay = v);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style: TextStyle(
                      color: colors.dangerText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: vend
                        ? AppPalette.indigo600
                        : AppPalette.emerald600,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      setSheetState(() => error = 'Please enter a name.');
                      return;
                    }
                    final notifier = ref.read(ledgerProvider.notifier);
                    if (existing != null) {
                      final updated = existing.copyWith(
                        partyType: partyType,
                        name: name,
                        phone: phoneCtrl.text.trim(),
                        note: noteCtrl.text.trim(),
                        dueType: dueType,
                        dueDay: dueDay,
                      );
                      await notifier.updateCustomer(updated);
                      if (ctx.mounted) Navigator.pop(ctx, updated);
                    } else {
                      final created = await notifier.addCustomer(
                        partyType: partyType,
                        name: name,
                        phone: phoneCtrl.text.trim(),
                        note: noteCtrl.text.trim(),
                        dueType: dueType,
                        dueDay: dueDay,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, created);
                    }
                  },
                  child: Text(
                    existing == null
                        ? (vend ? 'Add Vendor' : 'Add Customer')
                        : 'Save Changes',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<bool?> showLedgerEntrySheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<Customer> customers,
  LedgerEntryType initialType = LedgerEntryType.credit,
  String? initialCustomerId,
  LedgerEntry? existing,
}) async {
  if (customers.isEmpty) {
    final created = await showCustomerFormSheet(context: context, ref: ref);
    if (created == null || !context.mounted) return false;
    customers = [created];
    initialCustomerId = created.id;
  }

  var entryType = existing?.type ?? initialType;
  var selectedCustomerId = existing?.customerId ??
      (initialCustomerId != null &&
              customers.any((c) => c.id == initialCustomerId)
          ? initialCustomerId
          : customers.first.id);
  final amountCtrl = TextEditingController(
    text: existing != null
        ? (existing.amountPaise % 100 == 0
            ? (existing.amountPaise ~/ 100).toString()
            : (existing.amountPaise / 100).toStringAsFixed(2))
        : '',
  );
  final detailsCtrl = TextEditingController(text: existing?.itemDetails ?? '');
  final qtyNoteCtrl = TextEditingController(text: existing?.qtyNote ?? '');
  final slipCtrl = TextEditingController();
  final voiceCtrl = TextEditingController();
  var paymentMode =
      (existing?.paymentMode.isNotEmpty ?? false) ? existing!.paymentMode : 'UPI';
  var selectedDateTime = existing?.createdAt.toLocal() ?? DateTime.now();
  var billPhotoBase64 = existing?.billPhotoBase64 ?? '';
  Uint8List? billPhotoBytes;
  if (billPhotoBase64.isNotEmpty) {
    try {
      billPhotoBytes = base64Decode(billPhotoBase64);
    } catch (_) {}
  }
  bool showScanner = false;
  bool showVoiceFill = false;
  ParsedPaperSlip? parsedSlip;
  String? error;

  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final colors = AppColors.of(ctx);
        final isCredit = entryType == LedgerEntryType.credit;
        final targetParty = customers.firstWhere(
          (c) => c.id == selectedCustomerId,
          orElse: () => customers.first,
        );
        final vend = targetParty.isVendor;
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

        return Container(
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        existing != null
                            ? 'Edit Ledger Entry'
                            : (vend
                                ? (isCredit
                                    ? 'Add Vendor Stock Bill'
                                    : 'Record Vendor Payment')
                                : (isCredit
                                    ? 'Add Credit / Purchase'
                                    : 'Record Payment')),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedButton<LedgerEntryType>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: LedgerEntryType.credit,
                      label: Text(
                          vend ? 'Stock Bill' : 'Credit (Udhar)',
                          style: const TextStyle(fontSize: 12)),
                      icon: Icon(
                        vend
                            ? Icons.inventory_2_outlined
                            : Icons.shopping_cart_outlined,
                        size: 16,
                      ),
                    ),
                    ButtonSegment(
                      value: LedgerEntryType.payment,
                      label: Text(
                          vend ? 'Paid Vendor' : 'Payment (Jama)',
                          style: const TextStyle(fontSize: 12)),
                      icon: const Icon(Icons.check_circle_outline_rounded,
                          size: 16),
                    ),
                  ],
                  selected: {entryType},
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      setSheetState(() => entryType = sel.first);
                    }
                  },
                ),
                if (isCredit) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: colors.emeraldBg,
                            foregroundColor: colors.emeraldText,
                            side: BorderSide(color: colors.emeraldBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => setSheetState(() {
                            showScanner = !showScanner;
                            if (showScanner) showVoiceFill = false;
                          }),
                          icon: const Icon(Icons.document_scanner_outlined,
                              size: 16),
                          label: Text(
                            showScanner ? 'Hide Slip' : 'Paper Slip',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: colors.indigoBg,
                            foregroundColor: colors.indigoText,
                            side: BorderSide(color: colors.indigoBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => setSheetState(() {
                            showVoiceFill = !showVoiceFill;
                            if (showVoiceFill) showScanner = false;
                          }),
                          icon: const Icon(Icons.mic_none_rounded, size: 16),
                          label: const Text(
                            'Voice / Smart Fill',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (isCredit && showVoiceFill) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.indigoBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Speak via keyboard mic or type (English numbers):',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.indigoText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: voiceCtrl,
                          decoration: InputDecoration(
                            hintText: 'e.g. Ramesh 200 rice and oil',
                            filled: true,
                            fillColor: colors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppPalette.indigo600,
                          ),
                          onPressed: () {
                            final parsed = parseVoiceTranscript(
                              voiceCtrl.text,
                              customers,
                            );
                            setSheetState(() {
                              if (parsed.customerId != null) {
                                selectedCustomerId = parsed.customerId!;
                              }
                              if (parsed.amount != null) {
                                final v = parsed.amount!;
                                amountCtrl.text = v % 1 == 0
                                    ? v.toInt().toString()
                                    : v.toStringAsFixed(2);
                              }
                              if (parsed.itemDetails.isNotEmpty) {
                                detailsCtrl.text = parsed.itemDetails;
                              }
                              showVoiceFill = false;
                            });
                          },
                          child: const Text('Parse & Fill Entry'),
                        ),
                      ],
                    ),
                  ),
                ],
                if (isCredit && showScanner) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Paper Slip → Sum & Diff Check',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                slipCtrl.text = 'rice 100\noil 100';
                                setSheetState(() {
                                  parsedSlip =
                                      parsePaperSlipText(slipCtrl.text);
                                });
                              },
                              child: const Text('Sample 200',
                                  style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final picked =
                                        await ImagePicker().pickImage(
                                      source: ImageSource.camera,
                                      maxWidth: 900,
                                      imageQuality: 70,
                                    );
                                    if (picked == null) return;
                                    final bytes = await picked.readAsBytes();
                                    setSheetState(() {
                                      billPhotoBytes = bytes;
                                      billPhotoBase64 = base64Encode(bytes);
                                    });
                                  } catch (_) {}
                                },
                                icon: const Icon(Icons.camera_alt_outlined,
                                    size: 16),
                                label: const Text('Camera',
                                    style: TextStyle(fontSize: 11)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final picked =
                                        await ImagePicker().pickImage(
                                      source: ImageSource.gallery,
                                      maxWidth: 900,
                                      imageQuality: 70,
                                    );
                                    if (picked == null) return;
                                    final bytes = await picked.readAsBytes();
                                    setSheetState(() {
                                      billPhotoBytes = bytes;
                                      billPhotoBase64 = base64Encode(bytes);
                                    });
                                  } catch (_) {}
                                },
                                icon: const Icon(Icons.photo_library_outlined,
                                    size: 16),
                                label: const Text('Gallery',
                                    style: TextStyle(fontSize: 11)),
                              ),
                            ),
                          ],
                        ),
                        if (billPhotoBytes != null) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              billPhotoBytes!,
                              height: 110,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        TextField(
                          controller: slipCtrl,
                          maxLines: 4,
                          onChanged: (val) => setSheetState(() {
                            parsedSlip = parsePaperSlipText(val);
                          }),
                          decoration: InputDecoration(
                            labelText: 'Slip Lines (item amount)',
                            hintText: 'rice 100\noil 100\ntotal 200 (optional)',
                            filled: true,
                            fillColor: colors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        if (parsedSlip != null &&
                            parsedSlip!.items.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Items (${parsedSlip!.items.length}): ${parsedSlip!.items.map((i) => '${i.name} ₹${i.amount % 1 == 0 ? i.amount.toInt() : i.amount}').join(', ')}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Calculated Sum: ₹${parsedSlip!.computedTotal % 1 == 0 ? parsedSlip!.computedTotal.toInt() : parsedSlip!.computedTotal}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppPalette.emerald600,
                            ),
                          ),
                          if (parsedSlip!.diff != 0) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.dangerBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.dangerBorder),
                              ),
                              child: Text(
                                '⚠ Difference detected: Items sum ₹${parsedSlip!.computedTotal} vs Written ₹${parsedSlip!.writtenTotal} (Diff ₹${parsedSlip!.diff.abs()})',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: colors.dangerText,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppPalette.emerald600,
                            ),
                            onPressed: () {
                              final p = parsedSlip!;
                              setSheetState(() {
                                amountCtrl.text = p.computedTotal % 1 == 0
                                    ? p.computedTotal.toInt().toString()
                                    : p.computedTotal.toStringAsFixed(2);
                                detailsCtrl.text = p.items
                                    .map((i) =>
                                        '${i.name} (₹${i.amount % 1 == 0 ? i.amount.toInt() : i.amount})')
                                    .join(', ');
                                if (p.diff != 0) {
                                  qtyNoteCtrl.text =
                                      'Slip sum ₹${p.computedTotal} vs written ₹${p.writtenTotal}';
                                }
                                showScanner = false;
                              });
                            },
                            child: Text(
                              'Apply ₹${parsedSlip!.computedTotal % 1 == 0 ? parsedSlip!.computedTotal.toInt() : parsedSlip!.computedTotal} & Items',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCustomerId,
                  decoration: InputDecoration(
                    labelText: 'Customer / Vendor',
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: customers
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.name} (${c.isVendor ? 'Vendor' : 'Customer'})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => selectedCustomerId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  autofocus: existing == null,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount (₹) *',
                    prefixText: '₹ ',
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: isCredit
                        ? (vend
                            ? 'Stock / Goods Supplied'
                            : 'Purchase Info (Items / Products)')
                        : 'Payment Note',
                    hintText: isCredit
                        ? 'e.g. Rice 10kg, Cooking Oil 2L'
                        : 'e.g. Cash / UPI part payment',
                    filled: true,
                    fillColor: colors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: isCredit
                          ? TextField(
                              controller: qtyNoteCtrl,
                              decoration: InputDecoration(
                                labelText: 'Qty / Bill Note',
                                hintText: 'e.g. 2 bags • Bill #108',
                                filled: true,
                                fillColor: colors.inputFill,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            )
                          : DropdownButtonFormField<String>(
                              value: paymentMode,
                              decoration: InputDecoration(
                                labelText: 'Mode',
                                filled: true,
                                fillColor: colors.inputFill,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                                DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                                DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setSheetState(() => paymentMode = v);
                                }
                              },
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final pickedDate = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDateTime,
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 30)),
                          );
                          if (pickedDate == null || !ctx.mounted) return;
                          final pickedTime = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                          );
                          setSheetState(() {
                            selectedDateTime = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              pickedTime?.hour ?? selectedDateTime.hour,
                              pickedTime?.minute ?? selectedDateTime.minute,
                            );
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Date & Time',
                            filled: true,
                            fillColor: colors.inputFill,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            DateFormat('d MMM, h:mm a').format(selectedDateTime),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style: TextStyle(
                      color: colors.dangerText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        isCredit ? AppPalette.amber600 : AppPalette.emerald600,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    final parsed = double.tryParse(amountCtrl.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setSheetState(
                        () => error = 'Enter a valid amount greater than ₹0.',
                      );
                      return;
                    }
                    final amountPaise = (parsed * 100).round();
                    final details = detailsCtrl.text.trim().isNotEmpty
                        ? detailsCtrl.text.trim()
                        : (isCredit
                            ? (vend ? 'Stock purchase bill' : 'Credit purchase')
                            : (vend
                                ? 'Paid vendor ($paymentMode)'
                                : 'Payment ($paymentMode)'));

                    final notifier = ref.read(ledgerProvider.notifier);
                    if (existing != null) {
                      await notifier.updateEntry(
                        existing.copyWith(
                          customerId: selectedCustomerId,
                          type: entryType,
                          amountPaise: amountPaise,
                          itemDetails: details,
                          qtyNote: qtyNoteCtrl.text.trim(),
                          paymentMode: isCredit ? '' : paymentMode,
                          billPhotoBase64: billPhotoBase64,
                          createdAt: selectedDateTime,
                        ),
                      );
                    } else {
                      await notifier.addEntry(
                        customerId: selectedCustomerId,
                        type: entryType,
                        amountPaise: amountPaise,
                        itemDetails: details,
                        qtyNote: qtyNoteCtrl.text.trim(),
                        paymentMode: isCredit ? '' : paymentMode,
                        billPhotoBase64: billPhotoBase64,
                        createdAt: selectedDateTime,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                  child: Text(
                    existing != null
                        ? 'Update Entry'
                        : (isCredit
                            ? (vend ? 'Save Stock Bill' : 'Save Credit (Udhar)')
                            : (vend
                                ? 'Save Vendor Payment'
                                : 'Save Payment (Jama)')),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.dangerText,
                      side: BorderSide(color: colors.dangerBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () async {
                      await ref
                          .read(ledgerProvider.notifier)
                          .deleteEntry(existing.id);
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: const Text(
                      'Delete Entry',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> showWhatsAppReminderSheet({
  required BuildContext context,
  required ShopProfile shop,
  required Customer customer,
  required int pendingPaise,
}) async {
  final msgCtrl = TextEditingController(
    text: buildReminderMessage(
      shop: shop,
      customer: customer,
      pendingPaise: pendingPaise < 0 ? 0 : pendingPaise,
    ),
  );

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final colors = AppColors.of(ctx);
      final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
      return Container(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Send Bill / Reminder (₹0)',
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
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.emeraldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.emeraldBorder),
                ),
                child: Text(
                  'Zero coin charges. Send via WhatsApp or share via SMS if customer isn\'t on WhatsApp.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.emeraldText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 7,
                decoration: InputDecoration(
                  labelText: 'Message Preview',
                  filled: true,
                  fillColor: colors.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.emerald600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  final url = Uri.parse(
                    buildWhatsAppUrl(
                      phone: customer.phone,
                      message: msgCtrl.text,
                    ),
                  );
                  final launched = await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!launched && ctx.mounted) {
                    await Share.share(msgCtrl.text);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: Text(
                  customer.phone.trim().isNotEmpty
                      ? 'Send on WhatsApp (${customer.phone.trim()})'
                      : 'Send on WhatsApp',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await Share.share(msgCtrl.text);
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share / SMS'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: msgCtrl.text),
                        );
                        if (ctx.mounted) {
                          showAppToast(ctx, 'Message copied!');
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

enum _AuthSheetMode { signIn, signUp, resetPassword }

Future<void> showCloudAuthSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final cloud = ref.read(cloudSyncProvider);
  final apiCtrl = TextEditingController(text: cloud.apiUrl);
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final otpCtrl = TextEditingController();

  var mode = _AuthSheetMode.signIn;
  var otpSent = false;
  var showServerField = false;
  String? localError;
  String? infoMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colors = AppColors.of(ctx);
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          final state = ref.watch(cloudSyncProvider);

          Future<void> saveApiIfChanged() async {
            final next = apiCtrl.text.trim();
            if (next.isNotEmpty) {
              await ref.read(cloudSyncProvider.notifier).setApiUrl(next);
            }
          }

          Future<void> handleSendOtp() async {
            await saveApiIfChanged();
            setSheetState(() {
              localError = null;
              infoMsg = null;
            });
            final email = emailCtrl.text.trim();
            if (mode == _AuthSheetMode.signUp) {
              final name = nameCtrl.text.trim();
              if (name.isEmpty || !email.contains('@')) {
                setSheetState(
                  () => localError = 'Enter your name and a valid email address.',
                );
                return;
              }
              final ok = await ref
                  .read(cloudSyncProvider.notifier)
                  .sendSignupOtp(name: name, email: email);
              if (!ctx.mounted) return;
              if (ok) {
                setSheetState(() {
                  otpSent = true;
                  infoMsg = '6-digit verification code sent to $email.';
                });
              } else {
                setSheetState(
                  () => localError =
                      ref.read(cloudSyncProvider).errorMessage ??
                          'Could not send OTP.',
                );
              }
            } else if (mode == _AuthSheetMode.resetPassword) {
              if (!email.contains('@')) {
                setSheetState(() => localError = 'Enter a valid email address.');
                return;
              }
              final ok = await ref
                  .read(cloudSyncProvider.notifier)
                  .forgotPassword(email);
              if (!ctx.mounted) return;
              if (ok) {
                setSheetState(() {
                  otpSent = true;
                  infoMsg = 'If registered, a reset code was sent to $email.';
                });
              } else {
                setSheetState(
                  () => localError =
                      ref.read(cloudSyncProvider).errorMessage ??
                          'Request failed.',
                );
              }
            }
          }

          Future<void> handleSubmit() async {
            await saveApiIfChanged();
            setSheetState(() {
              localError = null;
              infoMsg = null;
            });
            final email = emailCtrl.text.trim();
            final password = passwordCtrl.text;

            if (mode == _AuthSheetMode.signIn) {
              if (!email.contains('@') || password.isEmpty) {
                setSheetState(
                  () => localError = 'Enter your email and password.',
                );
                return;
              }
              final ok = await ref
                  .read(cloudSyncProvider.notifier)
                  .login(email: email, password: password);
              if (!ctx.mounted) return;
              if (ok) {
                Navigator.pop(ctx);
                showAppToast(context, 'Signed in to PattuBook Cloud!');
              } else {
                setSheetState(
                  () => localError =
                      ref.read(cloudSyncProvider).errorMessage ?? 'Login failed.',
                );
              }
              return;
            }

            if (mode == _AuthSheetMode.signUp) {
              if (!otpSent) {
                await handleSendOtp();
                return;
              }
              final otp = otpCtrl.text.trim();
              if (otp.length != 6 || password.length < 6) {
                setSheetState(
                  () => localError =
                      'Enter the 6-digit OTP and a password (6+ chars).',
                );
                return;
              }
              final ok = await ref.read(cloudSyncProvider.notifier).register(
                    name: nameCtrl.text.trim(),
                    email: email,
                    password: password,
                    otp: otp,
                  );
              if (!ctx.mounted) return;
              if (ok) {
                Navigator.pop(ctx);
                showAppToast(context, 'Cloud account created!');
              } else {
                setSheetState(
                  () => localError =
                      ref.read(cloudSyncProvider).errorMessage ??
                          'Registration failed.',
                );
              }
              return;
            }

            if (!otpSent) {
              await handleSendOtp();
              return;
            }
            final otp = otpCtrl.text.trim();
            if (otp.length != 6 || password.length < 6) {
              setSheetState(
                () => localError =
                    'Enter the 6-digit reset OTP and new password (6+ chars).',
              );
              return;
            }
            final ok = await ref.read(cloudSyncProvider.notifier).resetPassword(
                  email: email,
                  otp: otp,
                  newPassword: password,
                );
            if (!ctx.mounted) return;
            if (ok) {
              setSheetState(() {
                mode = _AuthSheetMode.signIn;
                otpSent = false;
                otpCtrl.clear();
                passwordCtrl.clear();
                infoMsg = 'Password updated! Sign in with your new password.';
              });
            } else {
              setSheetState(
                () => localError =
                    ref.read(cloudSyncProvider).errorMessage ??
                        'Could not reset password.',
              );
            }
          }

          return Container(
            padding: EdgeInsets.fromLTRB(
              18,
              14,
              18,
              bottomInset + MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Cloud Backup Account',
                          style: TextStyle(
                            fontSize: 18,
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
                  Text(
                    'Optional Cloudflare D1 sync. Local offline ledger stays free & unlimited.',
                    style: TextStyle(fontSize: 11.5, color: colors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<_AuthSheetMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: _AuthSheetMode.signIn,
                        label: Text('Sign In', style: TextStyle(fontSize: 11)),
                      ),
                      ButtonSegment(
                        value: _AuthSheetMode.signUp,
                        label: Text('Sign Up', style: TextStyle(fontSize: 11)),
                      ),
                      ButtonSegment(
                        value: _AuthSheetMode.resetPassword,
                        label: Text('Reset', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (sel) {
                      if (sel.isEmpty) return;
                      setSheetState(() {
                        mode = sel.first;
                        otpSent = false;
                        localError = null;
                        infoMsg = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (mode == _AuthSheetMode.signUp) ...[
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Merchant / Owner Name',
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'merchant@example.com',
                      filled: true,
                      fillColor: colors.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if ((mode == _AuthSheetMode.signIn) ||
                      (mode != _AuthSheetMode.signIn && otpSent)) ...[
                    if (mode != _AuthSheetMode.signIn) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: otpCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: '6-Digit Email OTP',
                          counterText: '',
                          filled: true,
                          fillColor: colors.inputFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: passwordCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: mode == _AuthSheetMode.resetPassword
                            ? 'New Password (6+ chars)'
                            : 'Password',
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                  if (localError != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        localError!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.dangerText,
                        ),
                      ),
                    ),
                  ],
                  if (infoMsg != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.emeraldBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.emeraldBorder),
                      ),
                      child: Text(
                        infoMsg!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.emeraldText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.emerald600,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: state.busy ? null : handleSubmit,
                    child: Text(
                      state.busy
                          ? 'Please wait...'
                          : (mode == _AuthSheetMode.signIn
                              ? 'Sign In'
                              : (otpSent
                                  ? (mode == _AuthSheetMode.signUp
                                      ? 'Verify & Create Account'
                                      : 'Update Password')
                                  : 'Send 6-Digit Email OTP')),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (mode != _AuthSheetMode.signIn && otpSent)
                    TextButton(
                      onPressed: state.busy ? null : handleSendOtp,
                      child: const Text('Resend OTP Code'),
                    ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setSheetState(
                        () => showServerField = !showServerField,
                      ),
                      child: Text(
                        showServerField
                            ? 'Hide Worker URL'
                            : 'Configure Cloudflare Worker URL',
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  if (showServerField) ...[
                    TextField(
                      controller: apiCtrl,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: 'Cloudflare Worker URL',
                        hintText: kDefaultCloudApiUrl,
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );

  apiCtrl.dispose();
  nameCtrl.dispose();
  emailCtrl.dispose();
  passwordCtrl.dispose();
  otpCtrl.dispose();
}
