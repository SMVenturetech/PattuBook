import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class LedgerState {
  final bool initializing;
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;

  const LedgerState({
    this.initializing = true,
    required this.shop,
    this.customers = const [],
    this.entries = const [],
  });

  factory LedgerState.initial() => LedgerState(
        initializing: true,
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

class LedgerNotifier extends StateNotifier<LedgerState> {
  final LocalLedgerStorage _storage;

  LedgerNotifier(this._storage) : super(LedgerState.initial()) {
    _init();
  }

  Future<void> _init() async {
    final snap = await _storage.load();
    state = LedgerState(
      initializing: false,
      shop: snap.shop,
      customers: snap.customers,
      entries: snap.entries,
    );
  }

  Future<void> _persist() async {
    await _storage.save(
      LedgerSnapshot(
        shop: state.shop,
        customers: state.customers,
        entries: state.entries,
      ),
    );
  }

  Future<void> updateShop(ShopProfile shop) async {
    state = state.copyWith(shop: shop);
    await _persist();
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
    state = state.copyWith(customers: [c, ...state.customers]);
    await _persist();
    return c;
  }

  Future<void> updateCustomer(Customer updated) async {
    state = state.copyWith(
      customers: state.customers
          .map((c) => c.id == updated.id ? updated : c)
          .toList(),
    );
    await _persist();
  }

  Future<void> deleteCustomer(String customerId) async {
    state = state.copyWith(
      customers: state.customers.where((c) => c.id != customerId).toList(),
      entries: state.entries.where((e) => e.customerId != customerId).toList(),
    );
    await _persist();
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
    state = state.copyWith(entries: [entry, ...state.entries]);
    await _persist();
  }

  Future<void> updateEntry(LedgerEntry updated) async {
    state = state.copyWith(
      entries:
          state.entries.map((e) => e.id == updated.id ? updated : e).toList(),
    );
    await _persist();
  }

  Future<void> deleteEntry(String entryId) async {
    state = state.copyWith(
      entries: state.entries.where((e) => e.id != entryId).toList(),
    );
    await _persist();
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
    state = LedgerState(
      initializing: false,
      shop: snap.shop,
      customers: snap.customers,
      entries: snap.entries,
    );
    await _persist();
  }

  Future<void> clearAllData() async {
    state = state.copyWith(
      customers: const [],
      entries: const [],
    );
    await _persist();
  }

  Future<void> applyCloudSnapshot({
    ShopProfile? shop,
    required List<Customer> customers,
    required List<LedgerEntry> entries,
  }) async {
    final localPhotos = {
      for (final e in state.entries)
        if (e.billPhotoBase64.isNotEmpty) e.id: e.billPhotoBase64,
    };
    final mergedEntries = entries
        .map((e) => e.billPhotoBase64.isEmpty && localPhotos.containsKey(e.id)
            ? e.copyWith(billPhotoBase64: localPhotos[e.id]!)
            : e)
        .toList();

    state = LedgerState(
      initializing: false,
      shop: shop ?? state.shop,
      customers: customers,
      entries: mergedEntries,
    );
    await _persist();
  }
}

final ledgerProvider = StateNotifierProvider<LedgerNotifier, LedgerState>((ref) {
  return LedgerNotifier(ref.watch(localLedgerStorageProvider));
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
      initializing: false,
      apiUrl: session.apiUrl,
      token: session.token,
      user: session.user,
      lastSyncedAt: session.lastSyncedAt,
      clearError: true,
    );
    if (session.token != null && session.user != null) {
      await refreshPlan(silent: true);
    }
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
      await _ref.read(ledgerProvider.notifier).updateShop(res.shop);
      state = state.copyWith(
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
        busy: false,
        token: res.token,
        user: res.user,
        clearError: true,
      );
      final currentLedger = _ref.read(ledgerProvider);
      if (currentLedger.customers.isEmpty && currentLedger.entries.isEmpty) {
        await pullFromCloud();
      } else if (res.shop != null &&
          currentLedger.shop.shopName == 'My Store' &&
          currentLedger.shop.phone.isEmpty) {
        await _ref.read(ledgerProvider.notifier).updateShop(res.shop!);
      }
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

  Future<CloudSyncPushResult?> pushToCloud() async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      state = state.copyWith(errorMessage: 'Sign in first to backup to cloud.');
      return null;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final ledger = _ref.read(ledgerProvider);
      final res = await _service.pushLedger(
        apiUrl: state.apiUrl,
        token: token,
        shop: ledger.shop,
        customers: ledger.customers,
        entries: ledger.entries,
        replaceAll: true,
      );
      state = state.copyWith(
        busy: false,
        limits: res.limits,
        usage: CloudUsage(
          parties: res.syncedParties,
          entries: res.syncedEntries,
        ),
        lastSyncedAt: res.serverTime,
      );
      return res;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<CloudSyncPullResult?> pullFromCloud() async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      state = state.copyWith(errorMessage: 'Sign in first to restore from cloud.');
      return null;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final res = await _service.pullLedger(apiUrl: state.apiUrl, token: token);
      await _ref.read(ledgerProvider.notifier).applyCloudSnapshot(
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
      );
      return res;
    } catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<void> signOut() async {
    await _service.clearSession();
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
