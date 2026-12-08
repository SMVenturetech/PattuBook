import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../state/ledger_providers.dart';
import '../utils/ui_helpers.dart';

enum AuthMode { signIn, signUp, resetPassword }

enum SignInMethod { password, pin }

class AuthScreen extends ConsumerStatefulWidget {
  final AuthMode initialMode;

  const AuthScreen({
    super.key,
    this.initialMode = AuthMode.signIn,
  });

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late AuthMode _mode;
  SignInMethod _signInMethod = SignInMethod.password;
  bool _otpSent = false;
  bool _obscurePassword = true;
  bool _obscurePin = false;
  String? _localError;
  String? _infoMessage;

  final _nameCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final ledger = ref.read(ledgerProvider);
    if (ledger.shop.shopName != 'My Store') {
      _shopNameCtrl.text = ledger.shop.shopName;
    }
    if (ledger.shop.phone.isNotEmpty) {
      _phoneCtrl.text = ledger.shop.phone;
    }
    if (ledger.shop.upiId.isNotEmpty) {
      _upiCtrl.text = ledger.shop.upiId;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shopNameCtrl.dispose();
    _phoneCtrl.dispose();
    _upiCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _pinCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _generateRandomPin() {
    final pin = (1000 + Random.secure().nextInt(9000)).toString();
    setState(() {
      _pinCtrl.text = pin;
      _obscurePin = false;
      _localError = null;
    });
  }

  Future<void> _handleSendOtp() async {
    setState(() {
      _localError = null;
      _infoMessage = null;
    });
    final email = _emailCtrl.text.trim();
    if (_mode == AuthMode.signUp) {
      final name = _nameCtrl.text.trim();
      final shop = _shopNameCtrl.text.trim();
      if (name.isEmpty || shop.isEmpty || !email.contains('@')) {
        setState(() {
          _localError =
              'Enter Merchant Name, Shop Name, and a valid Email first.';
        });
        return;
      }
      final ok = await ref
          .read(cloudSyncProvider.notifier)
          .sendSignupOtp(name: name, email: email);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _otpSent = true;
          _infoMessage = '6-digit verification code sent to $email.';
        });
      } else {
        setState(() {
          _localError = ref.read(cloudSyncProvider).errorMessage ??
              'Could not send verification email.';
        });
      }
      return;
    }

    if (!email.contains('@')) {
      setState(() => _localError = 'Enter your registered email address.');
      return;
    }
    final ok = await ref.read(cloudSyncProvider.notifier).forgotPassword(email);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _otpSent = true;
        _infoMessage = 'If this email is registered, a reset code was sent.';
      });
    } else {
      setState(() {
        _localError =
            ref.read(cloudSyncProvider).errorMessage ?? 'Reset request failed.';
      });
    }
  }

  Future<void> _handleSubmit() async {
    setState(() {
      _localError = null;
      _infoMessage = null;
    });

    final email = _emailCtrl.text.trim();

    if (_mode == AuthMode.signIn) {
      if (!email.contains('@')) {
        setState(() => _localError = 'Enter a valid email address.');
        return;
      }
      if (_signInMethod == SignInMethod.pin) {
        final pin = _pinCtrl.text.trim();
        if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
          setState(() => _localError = 'Enter your 4-digit quick login PIN.');
          return;
        }
        final ok = await ref
            .read(cloudSyncProvider.notifier)
            .login(email: email, pin: pin);
        if (!mounted) return;
        if (ok) {
          showAppToast(context, 'Signed in with 4-digit PIN!');
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop(true);
          }
        } else {
          setState(() {
            _localError =
                ref.read(cloudSyncProvider).errorMessage ?? 'Login failed.';
          });
        }
        return;
      }

      final password = _passwordCtrl.text;
      if (password.isEmpty) {
        setState(() => _localError = 'Enter your password.');
        return;
      }
      final ok = await ref
          .read(cloudSyncProvider.notifier)
          .login(email: email, password: password);
      if (!mounted) return;
      if (ok) {
        showAppToast(context, 'Signed in to PattuBook!');
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      } else {
        setState(() {
          _localError =
              ref.read(cloudSyncProvider).errorMessage ?? 'Login failed.';
        });
      }
      return;
    }

    if (_mode == AuthMode.signUp) {
      final name = _nameCtrl.text.trim();
      final shopName = _shopNameCtrl.text.trim();
      final phone = _phoneCtrl.text.trim();
      final upiId = _upiCtrl.text.trim();
      final password = _passwordCtrl.text;
      final pin = _pinCtrl.text.trim();
      final otp = _otpCtrl.text.trim();

      if (name.isEmpty || shopName.isEmpty || !email.contains('@')) {
        setState(() {
          _localError = 'Merchant Name, Shop Name, and valid Email are required.';
        });
        return;
      }
      if (phone.isEmpty) {
        setState(() => _localError = 'Enter your Shop Phone Number.');
        return;
      }
      if (!_otpSent) {
        await _handleSendOtp();
        return;
      }
      if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
        setState(() => _localError = 'Enter the 6-digit Email OTP.');
        return;
      }
      if (password.length < 6) {
        setState(() {
          _localError = 'Password must be at least 6 characters.';
        });
        return;
      }
      if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
        setState(() {
          _localError =
              'Enter a 4-digit quick login PIN (or tap Random to generate one).';
        });
        return;
      }

      final ok = await ref.read(cloudSyncProvider.notifier).register(
            name: name,
            shopName: shopName,
            phone: phone,
            upiId: upiId,
            email: email,
            password: password,
            pin: pin,
            otp: otp,
          );
      if (!mounted) return;
      if (ok) {
        showAppToast(context, 'Account created & shop profile saved!');
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      } else {
        setState(() {
          _localError = ref.read(cloudSyncProvider).errorMessage ??
              'Registration failed.';
        });
      }
      return;
    }

    // Reset Password
    if (!_otpSent) {
      await _handleSendOtp();
      return;
    }
    final otp = _otpCtrl.text.trim();
    final newPassword = _passwordCtrl.text;
    if (!RegExp(r'^\d{6}$').hasMatch(otp) || newPassword.length < 6) {
      setState(() {
        _localError = 'Enter the 6-digit reset OTP and a new password (6+ chars).';
      });
      return;
    }
    final ok = await ref.read(cloudSyncProvider.notifier).resetPassword(
          email: email,
          otp: otp,
          newPassword: newPassword,
        );
    if (!mounted) return;
    if (ok) {
      setState(() {
        _mode = AuthMode.signIn;
        _signInMethod = SignInMethod.password;
        _otpSent = false;
        _otpCtrl.clear();
        _passwordCtrl.clear();
        _infoMessage = 'Password updated! Sign in with your new password.';
      });
    } else {
      setState(() {
        _localError = ref.read(cloudSyncProvider).errorMessage ??
            'Could not reset password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cloud = ref.watch(cloudSyncProvider);
    final lang = ref.watch(languageProvider);
    final s = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Image.asset(
                            'assets/images/pattubook_logo.png',
                            height: 54,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<AppLang>(
                        tooltip: s.languageLabel,
                        onSelected: (next) => ref
                            .read(cloudSyncProvider.notifier)
                            .setPreferredLanguage(next),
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
                                      color: l == lang
                                          ? AppPalette.emerald600
                                          : null,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppPalette.slate100,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AppPalette.slate200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.translate_rounded,
                                color: AppPalette.slate800,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                lang.shortCode,
                                style: const TextStyle(
                                  color: AppPalette.slate900,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.authTagline,
                    style: const TextStyle(
                      color: AppPalette.slate600,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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
                  SegmentedButton<AuthMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: AuthMode.signIn,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.signIn,
                              style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                      ButtonSegment(
                        value: AuthMode.signUp,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.signUp,
                              style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                      ButtonSegment(
                        value: AuthMode.resetPassword,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(s.reset,
                              style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (sel) {
                      if (sel.isEmpty) return;
                      setState(() {
                        _mode = sel.first;
                        _otpSent = false;
                        _localError = null;
                        _infoMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_mode == AuthMode.signIn) ...[
                    SegmentedButton<SignInMethod>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: SignInMethod.password,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(s.emailPlusPassword,
                                maxLines: 1,
                                style: const TextStyle(fontSize: 11.5)),
                          ),
                        ),
                        ButtonSegment(
                          value: SignInMethod.pin,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(s.emailPlusPin,
                                maxLines: 1,
                                style: const TextStyle(fontSize: 11.5)),
                          ),
                        ),
                      ],
                      selected: {_signInMethod},
                      onSelectionChanged: (sel) {
                        if (sel.isEmpty) return;
                        setState(() {
                          _signInMethod = sel.first;
                          _localError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_mode == AuthMode.signUp) ...[
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.merchantNameReq,
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _shopNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.shopNameReq,
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: s.phoneReq,
                        hintText: '10-digit mobile number',
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _upiCtrl,
                      decoration: InputDecoration(
                        labelText: s.upiOptional,
                        hintText: 'e.g. myshop@okaxis',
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
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: s.emailReq,
                      hintText: 'merchant@example.com',
                      filled: true,
                      fillColor: colors.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      suffixIcon: (_mode != AuthMode.signIn)
                          ? TextButton(
                              onPressed: cloud.busy ? null : _handleSendOtp,
                              child: Text(_otpSent ? s.resendOtp : s.sendOtp),
                            )
                          : null,
                    ),
                  ),
                  if (_mode == AuthMode.signUp ||
                      (_mode == AuthMode.resetPassword && _otpSent)) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: s.otp6Req,
                        hintText: '6-digit code',
                        counterText: '',
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                  if (_mode == AuthMode.signUp ||
                      (_mode == AuthMode.signIn &&
                          _signInMethod == SignInMethod.password) ||
                      (_mode == AuthMode.resetPassword && _otpSent)) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: _mode == AuthMode.resetPassword
                            ? s.newPasswordReq
                            : s.passwordReq,
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_mode == AuthMode.signUp ||
                      (_mode == AuthMode.signIn &&
                          _signInMethod == SignInMethod.pin)) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: _obscurePin,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: _mode == AuthMode.signUp
                            ? s.pinSignupReq
                            : s.pinLoginReq,
                        hintText: '4 digits (e.g. 4829)',
                        counterText: '',
                        filled: true,
                        fillColor: colors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        suffixIcon: _mode == AuthMode.signUp
                            ? TextButton.icon(
                                onPressed: _generateRandomPin,
                                icon: const Icon(
                                  Icons.casino_outlined,
                                  size: 16,
                                ),
                                label: Text(s.random),
                              )
                            : IconButton(
                                onPressed: () => setState(
                                  () => _obscurePin = !_obscurePin,
                                ),
                                icon: Icon(
                                  _obscurePin
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                      ),
                    ),
                  ],
                  if (_localError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _localError!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.dangerText,
                        ),
                      ),
                    ),
                  ],
                  if (_infoMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.emeraldBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.emeraldBorder),
                      ),
                      child: Text(
                        _infoMessage!,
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
                    onPressed: cloud.busy ? null : _handleSubmit,
                    child: Text(
                      cloud.busy
                          ? s.pleaseWait
                          : (_mode == AuthMode.signIn
                              ? (_signInMethod == SignInMethod.pin
                                  ? s.signInWithPin
                                  : s.signInWithPassword)
                              : (_mode == AuthMode.signUp
                                  ? (_otpSent
                                      ? s.verifyCreateAccount
                                      : s.sendSignupOtpBtn)
                                  : (_otpSent
                                      ? s.updatePassword
                                      : s.sendResetOtp))),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_mode == AuthMode.signIn) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => setState(() {
                        _mode = AuthMode.resetPassword;
                        _otpSent = false;
                        _localError = null;
                        _infoMessage = null;
                      }),
                      child: Text(s.forgotPassword),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
