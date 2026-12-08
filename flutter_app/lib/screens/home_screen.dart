import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';
import '../state/ledger_providers.dart';
import '../utils/ledger_utils.dart';
import '../utils/ui_helpers.dart';
import 'customer_ledger_screen.dart';
import 'invoice_view.dart';
import 'matrix_screen.dart';
import 'modals.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tabIndex = 0; // 0: Ledger, 1: Invoices, 2: Activity, 3: Settings
  PartyType _homePartyType = PartyType.customer;
  PeriodKind _homePeriod = PeriodKind.weekly;
  String _customerFilter = 'all'; // 'all' | 'due' | 'settled'
  String _vendorFilter = 'all'; // 'all' | 'due' | 'settled'
  String _searchQuery = '';

  String _activityPeriod = 'monthly'; // 'weekly' | 'monthly' | 'all'
  String _activityParty = 'all'; // 'all' | 'customer' | 'vendor'

  final _shopNameCtrl = TextEditingController();
  final _shopPhoneCtrl = TextEditingController();
  final _shopUpiCtrl = TextEditingController();
  String _syncedShopHash = '';

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _shopPhoneCtrl.dispose();
    _shopUpiCtrl.dispose();
    super.dispose();
  }

  void _syncShopControllers(ShopProfile shop) {
    final hash = '${shop.shopName}|${shop.phone}|${shop.upiId}';
    if (hash != _syncedShopHash) {
      _syncedShopHash = hash;
      _shopNameCtrl.text = shop.shopName;
      _shopPhoneCtrl.text = shop.phone;
      _shopUpiCtrl.text = shop.upiId;
    }
  }

  void _openDueNotificationsSheet(LedgerState ledger, AppStrings s, AppLang lang) {
    final alerts = getDueNotifications(ledger.customers, ledger.entries);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = AppColors.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.82,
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
                      s.dueAlertsTitle(alerts.length),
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
              if (alerts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.cardAlt,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.verified_rounded,
                          size: 28, color: AppPalette.emerald600),
                      const SizedBox(height: 6),
                      Text(
                        s.allDueOnTrack,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Set a customer or vendor\'s Due Day to see upcoming & overdue alerts here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: alerts.map((item) {
                      final vend = item.party.isVendor;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.cardAlt,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: item.due.isOverdue
                                ? colors.amberBorder
                                : colors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.party.name} (${vend ? 'Vendor' : 'Customer'})',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.due.isOverdue ? '⚠ ' : '🕒 '}${item.due.label}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: item.due.isOverdue
                                              ? colors.dangerText
                                              : colors.amberText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatPaise(item.summary.netPaise),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: vend
                                            ? AppPalette.amber600
                                            : AppPalette.emerald600,
                                      ),
                                    ),
                                    Text(
                                      vend ? 'To Pay' : 'To Receive',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
                                          builder: (_) => CustomerLedgerScreen(
                                            customerId: item.party.id,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Text(s.openLedger),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppPalette.emerald600,
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      showWhatsAppReminderSheet(
                                        context: context,
                                        shop: ledger.shop,
                                        customer: item.party,
                                        pendingPaise: item.summary.netPaise,
                                        initialLang: lang,
                                      );
                                    },
                                    child: Text(
                                      vend ? s.shareText : s.remindFree,
                                    ),
                                  ),
                                ),
                              ],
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

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(ledgerProvider);
    final lang = ref.watch(languageProvider);
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    _syncShopControllers(ledger.shop);

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tabIndex,
          children: [
            _buildHomeTab(ledger, colors, s, lang),
            MonthlyInvoiceView(
              shop: ledger.shop,
              customers: ledger.customers,
              entries: ledger.entries,
            ),
            _buildActivityTab(ledger, colors, s),
            _buildSettingsTab(ledger, colors, s, lang),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNavBar(
        activeIndex: _tabIndex,
        s: s,
        onSelect: (idx) => setState(() => _tabIndex = idx),
        onAddTap: () => showLedgerEntrySheet(
          context: context,
          ref: ref,
          customers: ledger.customers,
          initialType: LedgerEntryType.credit,
        ),
      ),
    );
  }

  void _openCloudAccountSheet(AppColors colors) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final cloud = sheetRef.watch(cloudSyncProvider);
            final ledger = sheetRef.watch(ledgerProvider);
            if (!cloud.isSignedIn) {
              return const SizedBox.shrink();
            }
            return Container(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(ctx).padding.bottom + 20,
              ),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cloud.user!.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              '${cloud.user!.shopName} • ${cloud.user!.email}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  if (cloud.lastSyncedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Last synced: ${formatLedgerDateTime(cloud.lastSyncedAt!)}',
                      style: TextStyle(fontSize: 11, color: colors.textMuted),
                    ),
                  ],
                  if (cloud.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        cloud.errorMessage!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: colors.dangerText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppPalette.emerald600,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: cloud.busy
                              ? null
                              : () async {
                                  final res = await sheetRef
                                      .read(cloudSyncProvider.notifier)
                                      .pushToCloud();
                                  if (mounted && res != null) {
                                    showAppToast(
                                      context,
                                      'Synced ${res.syncedParties} parties & ${res.syncedEntries} entries to cloud!',
                                    );
                                  }
                                },
                          icon:
                              const Icon(Icons.cloud_upload_rounded, size: 17),
                          label: Text(cloud.busy ? 'Syncing...' : 'Sync Up'),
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
                          onPressed: cloud.busy
                              ? null
                              : () async {
                                  final res = await sheetRef
                                      .read(cloudSyncProvider.notifier)
                                      .pullFromCloud();
                                  if (mounted && res != null) {
                                    showAppToast(
                                      context,
                                      'Restored ${res.customers.length} parties from cloud.',
                                    );
                                  }
                                },
                          icon: const Icon(Icons.cloud_download_rounded,
                              size: 17),
                          label: const Text('Restore'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            if (ledger.customers.isEmpty &&
                                ledger.entries.isEmpty) {
                              await sheetRef
                                  .read(cloudSyncProvider.notifier)
                                  .pullFromCloud();
                            }
                            final json = sheetRef
                                .read(ledgerProvider.notifier)
                                .exportBackupJson();
                            await Share.share(json,
                                subject: 'PattuBook Cloud Data JSON');
                          },
                          icon: const Icon(Icons.download_rounded, size: 17),
                          label: const Text('Export Cloud Data'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: cloud.busy
                            ? null
                            : () async {
                                await sheetRef
                                    .read(cloudSyncProvider.notifier)
                                    .signOut();
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  showAppToast(context, 'Signed out.');
                                }
                              },
                        child: Text(
                          'Sign Out',
                          style: TextStyle(color: colors.dangerText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(
    LedgerState ledger,
    AppColors colors,
    AppStrings s,
    AppLang lang,
  ) {
    final dueCount = getDueNotifications(ledger.customers, ledger.entries).length;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.all(2),
          child: Image.asset(
            'assets/icon/app_icon.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  s.appName,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                ledger.shop.shopName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<AppLang>(
          tooltip: s.languageLabel,
          onSelected: (next) =>
              ref.read(cloudSyncProvider.notifier).setPreferredLanguage(next),
          itemBuilder: (_) => AppLang.values
              .map(
                (l) => PopupMenuItem<AppLang>(
                  value: l,
                  child: Row(
                    children: [
                      Icon(
                        l == lang
                            ? Icons.check_rounded
                            : Icons.translate_rounded,
                        size: 16,
                        color: l == lang ? AppPalette.emerald600 : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l == AppLang.en
                            ? l.nativeName
                            : '${l.nativeName} (${l.englishName})',
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.translate_rounded,
                  size: 15,
                  color: colors.emeraldText,
                ),
                const SizedBox(width: 3),
                Text(
                  lang.shortCode,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 7),
        InkWell(
          onTap: () => _openDueNotificationsSheet(ledger, s, lang),
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: colors.border),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 20,
                  color: colors.textSecondary,
                ),
              ),
              if (dueCount > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppPalette.amber600,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.bg, width: 1.5),
                    ),
                    child: Text(
                      '$dueCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        InkWell(
          onTap: () => ref
              .read(themeModeProvider.notifier)
              .setMode(colors.isDark ? ThemeMode.light : ThemeMode.dark),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: colors.border),
            ),
            child: Icon(
              colors.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              size: 19,
              color: colors.isDark
                  ? const Color(0xFFFBBF24)
                  : colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHomeTab(
    LedgerState ledger,
    AppColors colors,
    AppStrings s,
    AppLang lang,
  ) {
    final totals = computeShopTotals(
      ledger.customers,
      ledger.entries,
      _homePeriod,
    );
    final isVendTab = _homePartyType == PartyType.vendor;
    final customersOnly =
        ledger.customers.where((c) => !c.isVendor).toList();
    final vendorsOnly = ledger.customers.where((c) => c.isVendor).toList();
    final activeList = isVendTab ? vendorsOnly : customersOnly;
    final activeFilter = isVendTab ? _vendorFilter : _customerFilter;

    final periodSuffix = _homePeriod == PeriodKind.weekly
        ? weekCompactLabel()
        : (_homePeriod == PeriodKind.monthly
            ? monthCompactLabel()
            : s.allTime);

    final activePeriodTotals =
        isVendTab ? totals.vendorPeriodTotals : totals.customerPeriodTotals;
    final box1Label = isVendTab ? s.stockBillsCaps : s.creditGivenCaps;
    final box2Label = isVendTab ? s.paidVendorCaps : s.collectedCaps;
    final netChange = activePeriodTotals.netPaise;
    final changeDir =
        netChange > 0 ? s.dirAdded : (netChange < 0 ? s.dirCleared : s.dirNoChange);

    final q = _searchQuery.trim().toLowerCase();
    final summaries = activeList
        .map((c) => computeCustomerSummary(c, ledger.entries))
        .where((s) {
      if (q.isNotEmpty &&
          !s.customer.name.toLowerCase().contains(q) &&
          !s.customer.phone.toLowerCase().contains(q)) {
        return false;
      }
      if (activeFilter == 'due') return s.netPaise > 0;
      if (activeFilter == 'settled') return s.netPaise <= 0;
      return true;
    }).toList()
      ..sort((a, b) {
        final ad = a.lastEntry?.createdAt ?? a.customer.createdAt;
        final bd = b.lastEntry?.createdAt ?? b.customer.createdAt;
        return bd.compareTo(ad);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
      children: [
        _buildHeader(ledger, colors, s, lang),
        const SizedBox(height: 16),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () =>
                          setState(() => _homePartyType = PartyType.customer),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.receivableCustomers,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatPaise(totals.headlineReceivablePaise),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: totals.headlineReceivablePaise > 0
                                    ? AppPalette.emerald600
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: colors.emeraldBg,
                              borderRadius: BorderRadius.circular(7),
                              border:
                                  Border.all(color: colors.emeraldBorder),
                            ),
                            child: Text(
                              periodSuffix,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: colors.emeraldText,
                              ),
                            ),
                          ),
                          if (_homePeriod != PeriodKind.allTime) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${s.allTimePrefix}: ${formatPaise(totals.allTimeReceivablePaise)}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 76,
                    margin: const EdgeInsets.symmetric(horizontal: 11),
                    color: colors.divider,
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () =>
                          setState(() => _homePartyType = PartyType.vendor),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.payableVendors,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatPaise(totals.headlinePayablePaise),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: totals.headlinePayablePaise > 0
                                    ? AppPalette.amber600
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: colors.amberBg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: colors.amberBorder),
                            ),
                            child: Text(
                              periodSuffix,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: colors.amberText,
                              ),
                            ),
                          ),
                          if (_homePeriod != PeriodKind.allTime) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${s.allTimePrefix}: ${formatPaise(totals.allTimePayablePaise)}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<PeriodKind>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: PeriodKind.weekly,
                    label: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.weekly,
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            weekCompactLabel(),
                            maxLines: 1,
                            style: TextStyle(fontSize: 9, color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ButtonSegment(
                    value: PeriodKind.monthly,
                    label: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.monthly,
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            monthCompactLabel(),
                            maxLines: 1,
                            style: TextStyle(fontSize: 9, color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ButtonSegment(
                    value: PeriodKind.allTime,
                    label: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.allTime,
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ),
                        Text(
                          'Matrix',
                          style: TextStyle(fontSize: 9, color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
                selected: {_homePeriod},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) {
                    setState(() => _homePeriod = sel.first);
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _PeriodStatBox(
                      label: box1Label,
                      value: formatPaise(activePeriodTotals.creditPaise),
                      bg: colors.amberBg,
                      border: colors.amberBorder,
                      fg: colors.amberText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PeriodStatBox(
                      label: box2Label,
                      value: formatPaise(activePeriodTotals.paidPaise),
                      bg: colors.emeraldBg,
                      border: colors.emeraldBorder,
                      fg: colors.emeraldText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PeriodStatBox(
                      label: s.balanceChangeCaps,
                      subLabel: changeDir,
                      value: formatPaise(netChange, signed: true),
                      bg: colors.cardAlt,
                      border: colors.border,
                      fg: netChange > 0
                          ? AppPalette.amber600
                          : (netChange < 0
                              ? AppPalette.emerald600
                              : colors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_homePeriod == PeriodKind.allTime)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: colors.emeraldBg,
                    foregroundColor: colors.emeraldText,
                    side: BorderSide(color: colors.emeraldBorder),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MatrixScreen(
                          initialPartyType: _homePartyType,
                          initialPeriod: _homePeriod,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.grid_on_rounded, size: 17),
                  label: Text(
                    s.openHistoricalMatrix,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MatrixScreen(
                            initialPartyType: _homePartyType,
                            initialPeriod: _homePeriod,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.grid_on_rounded, size: 15),
                    label: Text(
                      '${s.historicalMatrix} (${_homePeriod == PeriodKind.weekly ? s.weekly : s.monthly}) →',
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SegmentedButton<PartyType>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: PartyType.customer,
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  s.customersCount(customersOnly.length),
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            ButtonSegment(
              value: PartyType.vendor,
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  s.vendorsCount(vendorsOnly.length),
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          selected: {_homePartyType},
          onSelectionChanged: (sel) {
            if (sel.isNotEmpty) setState(() => _homePartyType = sel.first);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipBtn(
                      label: s.filterAll,
                      active: activeFilter == 'all',
                      activeColor: isVendTab
                          ? AppPalette.indigo600
                          : AppPalette.emerald600,
                      onTap: () => setState(() {
                        if (isVendTab) {
                          _vendorFilter = 'all';
                        } else {
                          _customerFilter = 'all';
                        }
                      }),
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: isVendTab ? s.filterToPay : s.filterDue,
                      active: activeFilter == 'due',
                      activeColor: isVendTab
                          ? AppPalette.indigo600
                          : AppPalette.emerald600,
                      onTap: () => setState(() {
                        if (isVendTab) {
                          _vendorFilter = 'due';
                        } else {
                          _customerFilter = 'due';
                        }
                      }),
                    ),
                    const SizedBox(width: 6),
                    _FilterChipBtn(
                      label: s.filterSettled,
                      active: activeFilter == 'settled',
                      activeColor: isVendTab
                          ? AppPalette.indigo600
                          : AppPalette.emerald600,
                      onTap: () => setState(() {
                        if (isVendTab) {
                          _vendorFilter = 'settled';
                        } else {
                          _customerFilter = 'settled';
                        }
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    isVendTab ? colors.indigoBg : colors.emeraldBg,
                foregroundColor:
                    isVendTab ? colors.indigoText : colors.emeraldText,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color:
                        isVendTab ? colors.indigoBorder : colors.emeraldBorder,
                  ),
                ),
              ),
              onPressed: () => showCustomerFormSheet(
                context: context,
                ref: ref,
                initialPartyType: _homePartyType,
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 15),
              label: Text(
                isVendTab ? s.addVendorShort : s.addCustomerShort,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: s.searchHint(isVendTab),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            filled: true,
            fillColor: colors.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.border),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: summaries.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        s.noMatchingParties(isVendTab),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.tapToAdd(isVendTab),
                        style: TextStyle(fontSize: 12, color: colors.textMuted),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < summaries.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.divider),
                      _PartyRow(
                        summary: summaries[i],
                        s: s,
                        due: computeDueStatus(
                          summaries[i].customer,
                          summaries[i],
                          ledger.entries,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CustomerLedgerScreen(
                                customerId: summaries[i].customer.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildActivityTab(LedgerState ledger, AppColors colors, AppStrings s) {
    final custMap = {for (final c in ledger.customers) c.id: c};
    final filtered = ledger.entries.where((e) {
      if (_activityPeriod == 'weekly' &&
          !isInPeriod(e.createdAt, PeriodKind.weekly)) {
        return false;
      }
      if (_activityPeriod == 'monthly' &&
          !isInPeriod(e.createdAt, PeriodKind.monthly)) {
        return false;
      }
      if (_activityParty != 'all') {
        final p = custMap[e.customerId];
        if (p == null) return false;
        if (_activityParty == 'customer' && p.isVendor) return false;
        if (_activityParty == 'vendor' && !p.isVendor) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    int creditSum = 0;
    int paidSum = 0;
    for (final e in filtered) {
      if (e.isCredit) {
        creditSum += e.amountPaise;
      } else {
        paidSum += e.amountPaise;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 108),
      children: [
        Text(
          s.shopActivity,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
                value: 'weekly',
                label: Text(weekCompactLabel(),
                    style: const TextStyle(fontSize: 11))),
            ButtonSegment(
                value: 'monthly',
                label: Text(monthCompactLabel(),
                    style: const TextStyle(fontSize: 11))),
            ButtonSegment(
                value: 'all',
                label: Text(s.allTime, style: const TextStyle(fontSize: 11))),
          ],
          selected: {_activityPeriod},
          onSelectionChanged: (sel) {
            if (sel.isNotEmpty) setState(() => _activityPeriod = sel.first);
          },
        ),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: 'all',
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(s.allParties, style: const TextStyle(fontSize: 11.5)),
              ),
            ),
            ButtonSegment(
              value: 'customer',
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child:
                    Text(s.customersOnly, style: const TextStyle(fontSize: 11.5)),
              ),
            ),
            ButtonSegment(
              value: 'vendor',
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(s.vendorsOnly, style: const TextStyle(fontSize: 11.5)),
              ),
            ),
          ],
          selected: {_activityParty},
          onSelectionChanged: (sel) {
            if (sel.isNotEmpty) setState(() => _activityParty = sel.first);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _PeriodStatBox(
                label: s.creditBillsCaps,
                value: formatPaise(creditSum),
                bg: colors.amberBg,
                border: colors.amberBorder,
                fg: colors.amberText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PeriodStatBox(
                label: s.paymentsCaps,
                value: formatPaise(paidSum),
                bg: colors.emeraldBg,
                border: colors.emeraldBorder,
                fg: colors.emeraldText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: filtered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    s.noMatchingEntries,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: colors.textMuted),
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < filtered.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.divider),
                      Builder(
                        builder: (_) {
                          final e = filtered[i];
                          final cust = custMap[e.customerId];
                          return ListTile(
                            onTap: cust == null
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CustomerLedgerScreen(
                                          customerId: cust.id,
                                        ),
                                      ),
                                    ),
                            title: Text(
                              '${cust?.name ?? 'Party'}${cust?.isVendor == true ? ' (Vendor)' : ''} • ${e.itemDetails}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '${formatLedgerDateTime(e.createdAt)}${e.qtyNote.isNotEmpty ? ' • ${e.qtyNote}' : ''}',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.textMuted,
                              ),
                            ),
                            trailing: Text(
                              '${e.isCredit ? '+' : '-'}${formatPaise(e.amountPaise)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: e.isCredit
                                    ? AppPalette.amber600
                                    : AppPalette.emerald600,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab(
    LedgerState ledger,
    AppColors colors,
    AppStrings s,
    AppLang lang,
  ) {
    final themeMode = ref.watch(themeModeProvider);
    final cloud = ref.watch(cloudSyncProvider);
    final staticUpiUri = buildUpiUri(
      upiId: ledger.shop.upiId,
      shopName: ledger.shop.shopName,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 108),
      children: [
        Text(
          s.shopUpiSettings,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.merchantProfile,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _shopNameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: s.shopBusinessName,
                  filled: true,
                  fillColor: colors.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _shopPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: s.shopPhoneNumber,
                  filled: true,
                  fillColor: colors.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _shopUpiCtrl,
                decoration: InputDecoration(
                  labelText: s.merchantUpiVpa,
                  hintText: 'e.g. shopname@okaxis',
                  filled: true,
                  fillColor: colors.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.emerald600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  final name = _shopNameCtrl.text.trim();
                  if (name.isEmpty) {
                    showAppToast(context, 'Shop name is required.');
                    return;
                  }
                  try {
                    await ref.read(ledgerProvider.notifier).updateShop(
                          ShopProfile(
                            shopName: name,
                            phone: _shopPhoneCtrl.text.trim(),
                            upiId: _shopUpiCtrl.text.trim(),
                          ),
                        );
                    if (mounted) {
                      showAppToast(context, 'Shop & UPI settings saved!');
                    }
                  } catch (e) {
                    if (mounted) {
                      showAppToast(context, e.toString());
                    }
                  }
                },
                child: Text(
                  s.saveShopSettings,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        if (staticUpiUri.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Text(
                  s.staticShopQr,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppPalette.slate200),
                  ),
                  child: QrImageView(
                    data: staticUpiUri,
                    version: QrVersions.auto,
                    size: 152,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  ledger.shop.upiId,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: ledger.shop.upiId),
                    );
                    if (mounted) showAppToast(context, 'Copied UPI ID!');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text(s.copyUpiId),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.languageLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppLang.values.map((l) {
                  final active = l == lang;
                  return ChoiceChip(
                    label: Text(
                      l == AppLang.en
                          ? l.nativeName
                          : '${l.nativeName} (${l.englishName})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : colors.textPrimary,
                      ),
                    ),
                    selected: active,
                    selectedColor: AppPalette.emerald600,
                    backgroundColor: colors.cardAlt,
                    side: BorderSide(
                      color: active ? AppPalette.emerald600 : colors.border,
                    ),
                    onSelected: (_) => ref
                        .read(cloudSyncProvider.notifier)
                        .setPreferredLanguage(l),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.appearance,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.themeSystem),
                    ),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.themeLight),
                    ),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.themeDark),
                    ),
                  ),
                ],
                selected: {themeMode},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) {
                    ref.read(themeModeProvider.notifier).setMode(sel.first);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.exportDataTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                cloud.isSignedIn
                    ? 'Export your cloud ledger data or manage your PattuBook account (${cloud.user!.email}).'
                    : 'Export your ledger data anytime.',
                style: TextStyle(fontSize: 12, color: colors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        if (cloud.isSignedIn &&
                            ledger.customers.isEmpty &&
                            ledger.entries.isEmpty) {
                          await ref
                              .read(cloudSyncProvider.notifier)
                              .pullFromCloud();
                        }
                        final json = ref
                            .read(ledgerProvider.notifier)
                            .exportBackupJson();
                        await Share.share(json,
                            subject: 'PattuBook Ledger Export JSON');
                      },
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(s.exportDataBtn),
                    ),
                  ),
                  if (cloud.isSignedIn) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.emerald600,
                        ),
                        onPressed: () => _openCloudAccountSheet(colors),
                        icon: const Icon(Icons.manage_accounts_rounded,
                            size: 17),
                        label: Text(s.accountBtn),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'PATTUBOOK • A PRODUCT OF SMVENTURE',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: colors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _PeriodStatBox extends StatelessWidget {
  final String label;
  final String? subLabel;
  final String value;
  final Color bg;
  final Color border;
  final Color fg;

  const _PeriodStatBox({
    required this.label,
    this.subLabel,
    required this.value,
    required this.bg,
    required this.border,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(15),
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
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
          if (subLabel != null) ...[
            const SizedBox(height: 1),
            Text(
              subLabel!,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: colors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterChipBtn({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? activeColor : colors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  final CustomerSummary summary;
  final AppStrings s;
  final DueStatus? due;
  final VoidCallback onTap;

  const _PartyRow({
    required this.summary,
    required this.s,
    this.due,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final vend = summary.customer.isVendor;
    final net = summary.netPaise;
    final last = summary.lastEntry;
    final subtitle = last != null
        ? '${vend ? (last.isCredit ? s.billTag : s.paidTag) : (last.isCredit ? s.creditTag : s.paidTag)} • ${formatShortDate(last.createdAt)}'
        : (summary.customer.phone.isNotEmpty
            ? summary.customer.phone
            : s.noEntriesYet);

    late Color badgeBg;
    late Color badgeBorder;
    late Color badgeFg;
    late String badgeLabel;
    late Color amtColor;

    if (vend) {
      if (net > 0) {
        badgeBg = colors.amberBg;
        badgeBorder = colors.amberBorder;
        badgeFg = colors.amberText;
        badgeLabel = s.badgeToPay;
        amtColor = AppPalette.amber600;
      } else if (net < 0) {
        badgeBg = colors.emeraldBg;
        badgeBorder = colors.emeraldBorder;
        badgeFg = colors.emeraldText;
        badgeLabel = s.badgeAdvancePaid;
        amtColor = AppPalette.emerald600;
      } else {
        badgeBg = colors.cardAlt;
        badgeBorder = colors.border;
        badgeFg = colors.textMuted;
        badgeLabel = s.badgeSettled;
        amtColor = colors.textMuted;
      }
    } else {
      if (net > 0) {
        badgeBg = colors.emeraldBg;
        badgeBorder = colors.emeraldBorder;
        badgeFg = colors.emeraldText;
        badgeLabel = s.badgeToReceive;
        amtColor = AppPalette.emerald600;
      } else if (net < 0) {
        badgeBg = colors.amberBg;
        badgeBorder = colors.amberBorder;
        badgeFg = colors.amberText;
        badgeLabel = s.badgeAdvance;
        amtColor = AppPalette.amber600;
      } else {
        badgeBg = colors.cardAlt;
        badgeBorder = colors.border;
        badgeFg = colors.textMuted;
        badgeLabel = s.badgeSettled;
        amtColor = colors.textMuted;
      }
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            CustomerAvatar(
              customerId: summary.customer.id,
              name: summary.customer.name,
              isVendor: vend,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.customer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.textMuted,
                    ),
                  ),
                  if (due != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${due!.isOverdue ? '⚠ ' : '🕒 '}${due!.label}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: due!.isOverdue
                            ? colors.dangerText
                            : colors.amberText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPaise(net.abs()),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: amtColor,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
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

class _BottomNavBar extends StatelessWidget {
  final int activeIndex;
  final AppStrings s;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddTap;

  const _BottomNavBar({
    required this.activeIndex,
    required this.s,
    required this.onSelect,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  icon: Icons.menu_book_rounded,
                  label: s.tabLedger,
                  active: activeIndex == 0,
                  onTap: () => onSelect(0),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: Icons.receipt_long_rounded,
                  label: s.tabInvoices,
                  active: activeIndex == 1,
                  onTap: () => onSelect(1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Transform.translate(
                  offset: const Offset(0, -14),
                  child: InkWell(
                    onTap: onAddTap,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppPalette.emerald600, AppPalette.teal500],
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.bg, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: AppPalette.emerald600.withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: Icons.show_chart_rounded,
                  label: s.tabActivity,
                  active: activeIndex == 2,
                  onTap: () => onSelect(2),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: Icons.settings_rounded,
                  label: s.tabSettings,
                  active: activeIndex == 3,
                  onTap: () => onSelect(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = active ? AppPalette.emerald600 : colors.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
