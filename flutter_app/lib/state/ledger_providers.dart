import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../models/ledger_models.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_ledger_storage.dart';

final localLedgerStorageProvider = Provider<LocalLedgerStorage>(
  (ref) => LocalLedgerStorage(),
);

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final LocalLedgerStorage _storage;

  ThemeModeNotifier(this._storage) : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final saved = await _storage.getThemeMode();
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    } else {
      state = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final raw = mode == ThemeMode.light
        ? 'light'
        : (mode == ThemeMode.dark ? 'dark' : 'system');
    await _storage.setThemeMode(raw);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(localLedgerStorageProvider));
});

class LanguageNotifier extends StateNotifier<AppLang> {
  final LocalLedgerStorage _storage;

  LanguageNotifier(this._storage) : super(AppLang.en) {
    _load();
  }

  Future<void> _load() async {
    final saved = await _storage.getPreferredLang();
    if (saved.isNotEmpty) {
      state = AppLang.fromCode(saved);
    }
  }

  Future<void> setLangLocal(AppLang lang) async {
    state = lang;
    await _storage.setPreferredLang(lang.code);
  }
}

final languageProvider =
    StateNotifierProvider<LanguageNotifier, AppLang>((ref) {
  return LanguageNotifier(ref.watch(localLedgerStorageProvider));
});

final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings.of(ref.watch(languageProvider));
});

class LedgerState {
  final bool initializing;
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;

  const LedgerState({
    this.initializing = false,
    required this.shop,
    this.customers = const [],
    this.entries = const [],
  });

  factory LedgerState.initial() => LedgerState(
        initializing: false,
        shop: ShopProfile.defaults(),
      );

  LedgerState copyWith({
    bool? initializing,
    ShopProfile? shop,
    List<Customer>? customers,
    List<LedgerEntry>? entries,
  }) {
    return LedgerState(
      initializing: initializing ?? this.initializing,
      shop: shop ?? this.shop,
      customers: customers ?? this.customers,
      entries: entries ?? this.entries,
    );
  }
}

/// Manages ledger state backed directly by Cloudflare D1 (no local DB storage).
class LedgerNotifier extends StateNotifier<LedgerState> {
  final LocalLedgerStorage _storage;
  final Ref _ref;

  LedgerNotifier(this._storage, this._ref) : super(LedgerState.initial());

  Future<void> _commitToCloud(LedgerState next) async {
    await _ref.read(cloudSyncProvider.notifier).pushSnapshotOrThrow(
          shop: next.shop,
          customers: next.customers,
          entries: next.entries,
        );
    state = next;
  }

  Future<void> updateShop(ShopProfile shop) async {
    await _commitToCloud(state.copyWith(shop: shop));
  }

  Future<Customer> addCustomer({
    PartyType partyType = PartyType.customer,
    required String name,
    String phone = '',
    String note = '',
    DueScheduleType dueType = DueScheduleType.none,
    int dueDay = 7,
  }) async {
    final prefix = partyType == PartyType.vendor ? 'v_' : 'c_';
    final c = Customer(
      id: '$prefix${DateTime.now().microsecondsSinceEpoch}',
      partyType: partyType,
      name: name.trim(),
      phone: phone.trim(),
      note: note.trim(),
      dueType: dueType,
      dueDay: dueDay,
      createdAt: DateTime.now(),
    );
    await _commitToCloud(state.copyWith(customers: [c, ...state.customers]));
    return c;
  }

  Future<void> updateCustomer(Customer updated) async {
    final nextCustomers =
        state.customers.map((c) => c.id == updated.id ? updated : c).toList();
    await _commitToCloud(state.copyWith(customers: nextCustomers));
  }

  Future<void> deleteCustomer(String customerId) async {
    final nextCustomers =
        state.customers.where((c) => c.id != customerId).toList();
    final nextEntries =
        state.entries.where((e) => e.customerId != customerId).toList();
    await _commitToCloud(
      state.copyWith(customers: nextCustomers, entries: nextEntries),
    );
  }

  Future<void> addEntry({
    required String customerId,
    required LedgerEntryType type,
    required int amountPaise,
    required String itemDetails,
    String qtyNote = '',
    String paymentMode = '',
    String billPhotoBase64 = '',
    DateTime? createdAt,
  }) async {
    final entry = LedgerEntry(
      id: 'e_${DateTime.now().microsecondsSinceEpoch}',
      customerId: customerId,
      type: type,
      amountPaise: amountPaise,
      itemDetails: itemDetails.trim(),
      qtyNote: qtyNote.trim(),
      paymentMode: type == LedgerEntryType.payment ? paymentMode.trim() : '',
      billPhotoBase64: billPhotoBase64,
      createdAt: createdAt ?? DateTime.now(),
    );
    await _commitToCloud(state.copyWith(entries: [entry, ...state.entries]));
  }

  Future<void> updateEntry(LedgerEntry updated) async {
    final nextEntries =
        state.entries.map((e) => e.id == updated.id ? updated : e).toList();
    await _commitToCloud(state.copyWith(entries: nextEntries));
  }

  Future<void> deleteEntry(String entryId) async {
    final nextEntries = state.entries.where((e) => e.id != entryId).toList();
    await _commitToCloud(state.copyWith(entries: nextEntries));
  }

  String exportBackupJson() {
    return _storage.encodeJson(
      LedgerSnapshot(
        shop: state.shop,
        customers: state.customers,
        entries: state.entries,
      ),
    );
  }

  Future<void> importBackupJson(String raw) async {
    final snap = _storage.decodeJson(raw);
    await _commitToCloud(
      LedgerState(
        initializing: false,
        shop: snap.shop,
        customers: snap.customers,
        entries: snap.entries,
      ),
    );
  }

  Future<void> clearAllData() async {
    await _commitToCloud(
      state.copyWith(
        customers: const [],
        entries: const [],
      ),
    );
  }

  void applyCloudSnapshot({
    ShopProfile? shop,
    required List<Customer> customers,
    required List<LedgerEntry> entries,
  }) {
    state = LedgerState(
      initializing: false,
      shop: shop ?? state.shop,
      customers: customers,
      entries: entries,
    );
  }

  void resetInMemory() {
    state = LedgerState.initial();
  }
}

final ledgerProvider = StateNotifierProvider<LedgerNotifier, LedgerState>((ref) {
  return LedgerNotifier(ref.watch(localLedgerStorageProvider), ref);
});

final cloudSyncServiceProvider = Provider<CloudSyncService>(
  (ref) => CloudSyncService(),
);

class CloudSyncState {
  final bool initializing;
  final bool busy;
  final String apiUrl;
  final String? token;
  final CloudUser? user;
  final CloudPlanLimits limits;
  final CloudUsage? usage;
  final DateTime? lastSyncedAt;
  final String? errorMessage;

  const CloudSyncState({
    this.initializing = true,
    this.busy = false,
    this.apiUrl = kDefaultCloudApiUrl,
    this.token,
    this.user,
    this.limits = const CloudPlanLimits(maxParties: 100, maxEntries: 1000),
    this.usage,
    this.lastSyncedAt,
    this.errorMessage,
  });

  bool get isSignedIn => token != null && token!.isNotEmpty && user != null;
  bool get isPro => user?.isPro ?? false;
  bool get needsLanguageSetup =>
      isSignedIn && (user?.preferredLang.isEmpty ?? true);

  CloudSyncState copyWith({
    bool? initializing,
    bool? busy,
    String? apiUrl,
    String? token,
    bool clearToken = false,
    CloudUser? user,
    bool clearUser = false,
    CloudPlanLimits? limits,
    CloudUsage? usage,
    DateTime? lastSyncedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CloudSyncState(
      initializing: initializing ?? this.initializing,
      busy: busy ?? this.busy,
      apiUrl: apiUrl ?? this.apiUrl,
      token: clearToken ? null : (token ?? this.token),
      user: clearUser ? null : (user ?? this.user),
      limits: limits ?? this.limits,
      usage: usage ?? this.usage,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CloudSyncNotifier extends StateNotifier<CloudSyncState> {
  final CloudSyncService _service;
  final Ref _ref;

  CloudSyncNotifier(this._service, this._ref) : super(const CloudSyncState()) {
    _init();
  }

  Future<void> _init() async {
    final session = await _service.loadSession();
    state = state.copyWith(
      apiUrl: session.apiUrl,
      token: session.token,
      user: session.user,
      lastSyncedAt: session.lastSyncedAt,
      clearError: true,
    );
    if (session.token != null && session.user != null) {
      final userLang = session.user!.preferredLang;
      if (userLang.isNotEmpty) {
        await _ref
            .read(languageProvider.notifier)
            .setLangLocal(AppLang.fromCode(userLang));
      }
      await pullFromCloud(silent: true);
      await refreshPlan(silent: true);
    }
    state = state.copyWith(initializing: false);
  }

  Future<void> setApiUrl(String url) async {
    final normalized = await _service.saveApiUrl(url);
    state = state.copyWith(apiUrl: normalized, clearError: true);
  }

  Future<bool> sendSignupOtp({
    required String name,
    required String email,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _service.sendSignupOtp(
        apiUrl: state.apiUrl,
        name: name,
        email: email,
      );
      state = state.copyWith(busy: false);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String shopName,
    required String phone,
    required String upiId,
    required String email,
    required String password,
    required String pin,
    required String otp,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final res = await _service.register(
        apiUrl: state.apiUrl,
        name: name,
        shopName: shopName,
        phone: phone,
        upiId: upiId,
        email: email,
        password: password,
        pin: pin,
        otp: otp,
      );
      _ref.read(ledgerProvider.notifier).applyCloudSnapshot(
            shop: res.shop,
            customers: const [],
            entries: const [],
          );
      state = state.copyWith(
        initializing: false,
        busy: false,
        token: res.token,
        user: res.user,
        clearError: true,
      );
      await refreshPlan(silent: true);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> login({
    required String email,
    String? password,
    String? pin,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final res = await _service.login(
        apiUrl: state.apiUrl,
        email: email,
        password: password,
        pin: pin,
      );
      state = state.copyWith(
        initializing: false,
        busy: false,
        token: res.token,
        user: res.user,
        clearError: true,
      );
      if (res.user.preferredLang.isNotEmpty) {
        await _ref
            .read(languageProvider.notifier)
            .setLangLocal(AppLang.fromCode(res.user.preferredLang));
      }
      await pullFromCloud(silent: true);
      await refreshPlan(silent: true);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> forgotPassword(String email) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _service.forgotPassword(apiUrl: state.apiUrl, email: email);
      state = state.copyWith(busy: false);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _service.resetPassword(
        apiUrl: state.apiUrl,
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      state = state.copyWith(busy: false);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> refreshPlan({bool silent = false}) async {
    final token = state.token;
    if (token == null || token.isEmpty) return;
    if (!silent) state = state.copyWith(busy: true, clearError: true);
    try {
      final status = await _service.fetchPlan(apiUrl: state.apiUrl, token: token);
      final updatedUser = state.user == null
          ? null
          : CloudUser(
              id: state.user!.id,
              name: state.user!.name,
              shopName: state.user!.shopName,
              phone: state.user!.phone,
              upiId: state.user!.upiId,
              hasPin: state.user!.hasPin,
              preferredLang: state.user!.preferredLang,
              email: state.user!.email,
              plan: status.plan,
              planExpiresAt: status.planExpiresAt,
              createdAt: state.user!.createdAt,
            );
      if (updatedUser != null) {
        await _service.updateSavedUser(updatedUser);
      }
      state = state.copyWith(
        busy: false,
        user: updatedUser,
        limits: status.limits,
        usage: status.usage,
      );
    } catch (e) {
      if (!silent) {
        state = state.copyWith(busy: false, errorMessage: e.toString());
      }
    }
  }

  Future<CloudSyncPushResult> pushSnapshotOrThrow({
    required ShopProfile shop,
    required List<Customer> customers,
    required List<LedgerEntry> entries,
  }) async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      throw const CloudApiException('Sign in required to save data.');
    }
    final res = await _service.pushLedger(
      apiUrl: state.apiUrl,
      token: token,
      shop: shop,
      customers: customers,
      entries: entries,
      replaceAll: true,
    );
    state = state.copyWith(
      limits: res.limits,
      usage: CloudUsage(
        parties: res.syncedParties,
        entries: res.syncedEntries,
      ),
      lastSyncedAt: res.serverTime,
      clearError: true,
    );
    return res;
  }

  Future<CloudSyncPushResult?> pushToCloud({bool silent = false}) async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      if (!silent) {
        state =
            state.copyWith(errorMessage: 'Sign in first to sync to cloud.');
      }
      return null;
    }
    if (!silent) {
      state = state.copyWith(busy: true, clearError: true);
    }
    try {
      final ledger = _ref.read(ledgerProvider);
      final res = await pushSnapshotOrThrow(
        shop: ledger.shop,
        customers: ledger.customers,
        entries: ledger.entries,
      );
      if (!silent) state = state.copyWith(busy: false);
      return res;
    } catch (e) {
      if (!silent) {
        state = state.copyWith(busy: false, errorMessage: e.toString());
      }
      return null;
    }
  }

  Future<CloudSyncPullResult?> pullFromCloud({bool silent = false}) async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      if (!silent) {
        state =
            state.copyWith(errorMessage: 'Sign in first to load cloud data.');
      }
      return null;
    }
    if (!silent) {
      state = state.copyWith(busy: true, clearError: true);
    }
    try {
      final res = await _service.pullLedger(apiUrl: state.apiUrl, token: token);
      _ref.read(ledgerProvider.notifier).applyCloudSnapshot(
            shop: res.shop,
            customers: res.customers,
            entries: res.entries,
          );
      state = state.copyWith(
        busy: false,
        user: res.user,
        limits: res.limits,
        usage: CloudUsage(
          parties: res.customers.length,
          entries: res.entries.length,
        ),
        lastSyncedAt: res.serverTime,
        clearError: true,
      );
      if (res.user.preferredLang.isNotEmpty) {
        await _ref
            .read(languageProvider.notifier)
            .setLangLocal(AppLang.fromCode(res.user.preferredLang));
      }
      return res;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<void> setPreferredLanguage(AppLang lang) async {
    await _ref.read(languageProvider.notifier).setLangLocal(lang);
    final currentUser = state.user;
    if (currentUser != null) {
      final optimistic = currentUser.copyWith(preferredLang: lang.code);
      state = state.copyWith(user: optimistic);
      await _service.updateSavedUser(optimistic);
    }
    final token = state.token;
    if (token != null && token.isNotEmpty) {
      try {
        final serverUser = await _service.updatePreferredLanguage(
          apiUrl: state.apiUrl,
          token: token,
          lang: lang,
        );
        if (serverUser != null) {
          state = state.copyWith(user: serverUser);
        }
      } catch (_) {
        // Keep local preference active even if transient network error
      }
    }
  }

  Future<void> signOut() async {
    await _service.clearSession();
    _ref.read(ledgerProvider.notifier).resetInMemory();
    state = CloudSyncState(
      initializing: false,
      apiUrl: state.apiUrl,
    );
  }

  Future<bool> deleteCloudAccount() async {
    final token = state.token;
    if (token == null || token.isEmpty) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _service.deleteAccount(apiUrl: state.apiUrl, token: token);
      _ref.read(ledgerProvider.notifier).resetInMemory();
      state = CloudSyncState(
        initializing: false,
        apiUrl: state.apiUrl,
      );
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return false;
    }
  }
}

final cloudSyncProvider =
    StateNotifierProvider<CloudSyncNotifier, CloudSyncState>((ref) {
  return CloudSyncNotifier(ref.watch(cloudSyncServiceProvider), ref);
});
