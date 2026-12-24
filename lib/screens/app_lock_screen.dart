// lib/screens/app_lock_screen.dart
// Biometric + 4-6 digit PIN lock gate with auto-lock timeout and PIN setup flow.
// Mirrors Expensy App Lock architecture styled with IT Box TechnicalPalette.
import 'package:material_ui/material_ui.dart';
import '../services/app_lock_service.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';

class AppLockGate extends StatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final _lock = AppLockService();
  bool _locked = false;
  bool _showPrivacyCurtain = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lock.addListener(_onLockChanged);
    if (_lock.appLockEnabled) {
      _locked = true;
    }
    _lock.setSecureFlag(_lock.appLockEnabled && _lock.privacyScreenEnabled);
  }

  @override
  void dispose() {
    _lock.removeListener(_onLockChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onLockChanged() {
    if (!mounted) {
      return;
    }
    if (!_lock.appLockEnabled && (_locked || _showPrivacyCurtain)) {
      setState(() {
        _locked = false;
        _showPrivacyCurtain = false;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_lock.appLockEnabled) {
      if (_showPrivacyCurtain) {
        setState(() => _showPrivacyCurtain = false);
      }
      return;
    }

    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_lock.privacyScreenEnabled && !_showPrivacyCurtain) {
        setState(() => _showPrivacyCurtain = true);
      }
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_showPrivacyCurtain) {
        setState(() => _showPrivacyCurtain = false);
      }
      final paused = _pausedAt;
      _pausedAt = null;
      if (paused != null && !_locked) {
        final elapsed = DateTime.now().difference(paused).inSeconds;
        if (elapsed < 0 || elapsed >= _lock.appLockTimeoutSeconds) {
          setState(() => _locked = true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _lock.appLockEnabled;
    final privacy = _lock.privacyScreenEnabled;

    if (enabled && _locked) {
      return _AppLockOverlay(
        onUnlocked: () {
          if (mounted) {
            setState(() => _locked = false);
          }
        },
      );
    }

    final showCurtain = enabled && privacy && _showPrivacyCurtain;
    if (!showCurtain) {
      return widget.child;
    }

    final p = TechnicalPalette.of(context);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: ColoredBox(
            color: p.isAmoled ? Colors.black : p.background,
            child: Center(
              child: Icon(
                Icons.lock_rounded,
                size: 48,
                color: p.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppLockOverlay extends StatefulWidget {
  final VoidCallback onUnlocked;
  const _AppLockOverlay({required this.onUnlocked});

  @override
  State<_AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends State<_AppLockOverlay> {
  final _lockService = AppLockService();
  String _pin = '';
  bool _canBio = false;
  bool _error = false;
  int _failedAttempts = 0;

  @override
  void initState() {
    super.initState();
    _initBio();
  }

  Future<void> _initBio() async {
    if (!_lockService.biometricUnlockEnabled) {
      return;
    }
    final can = await _lockService.canUseBiometrics();
    if (!mounted) {
      return;
    }
    setState(() => _canBio = can);
    if (can) {
      _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await _lockService.authenticateBiometric(
      title: 'Unlock IT Box',
      subtitle: 'Use biometrics to access IT operations',
      cancelLabel: 'Use PIN',
    );
    if (ok && mounted) {
      AppHaptics.tap(context, HapticStrength.medium);
      widget.onUnlocked();
    }
  }

  void _onDigit(String d) {
    if (_pin.length >= 6) {
      return;
    }
    AppHaptics.tap(context, HapticStrength.light);
    setState(() {
      _error = false;
      _pin += d;
    });
    if (_pin.length >= 4) {
      _autoCheckPin();
    }
  }

  Future<void> _autoCheckPin() async {
    final candidate = _pin;
    final ok = await _lockService.verifyPin(candidate);
    if (!mounted || _pin != candidate) {
      return;
    }
    if (ok) {
      AppHaptics.tap(context, HapticStrength.medium);
      widget.onUnlocked();
    } else if (candidate.length == 6) {
      _markError();
    }
  }

  Future<void> _submitPin() async {
    if (_pin.length < 4) {
      return;
    }
    final ok = await _lockService.verifyPin(_pin);
    if (!mounted) {
      return;
    }
    if (ok) {
      AppHaptics.tap(context, HapticStrength.medium);
      widget.onUnlocked();
    } else {
      _markError();
    }
  }

  void _markError() {
    AppHaptics.tap(context, HapticStrength.heavy);
    setState(() {
      _error = true;
      _failedAttempts++;
      _pin = '';
    });
  }

  void _onBackspace() {
    if (_pin.isEmpty) {
      return;
    }
    AppHaptics.tap(context, HapticStrength.light);
    setState(() {
      _error = false;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = TechnicalPalette.of(context);

    return Scaffold(
      backgroundColor: p.isAmoled ? Colors.black : p.background,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: p.raised,
                shape: BoxShape.circle,
                border: Border.all(color: p.hairlineStrong, width: 1),
              ),
              child: Icon(Icons.lock_rounded, size: 32, color: p.textPrimary),
            ),
            const SizedBox(height: 18),
            Text(
              'IT Box is Locked',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error
                  ? 'Incorrect PIN ($_failedAttempts failed attempt${_failedAttempts == 1 ? '' : 's'})'
                  : 'Enter your PIN to continue',
              style: TextStyle(
                fontSize: 13.5,
                color: _error ? p.negative : p.textSecondary,
                fontWeight: _error ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (i) {
                final filled = i < _pin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: filled ? 14 : 12,
                  height: filled ? 14 : 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? (_error ? p.negative : p.primaryFill)
                        : Colors.transparent,
                    border: Border.all(
                      color: _error
                          ? p.negative
                          : (filled ? p.primaryFill : p.textMuted),
                      width: 1.8,
                    ),
                  ),
                );
              }),
            ),
            const Spacer(flex: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                children: [
                  _pinRow(['1', '2', '3']),
                  const SizedBox(height: 14),
                  _pinRow(['4', '5', '6']),
                  const SizedBox(height: 14),
                  _pinRow(['7', '8', '9']),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _actionKey(
                        icon: _canBio
                            ? Icons.fingerprint_rounded
                            : Icons.check_rounded,
                        onTap: _canBio ? _tryBiometric : _submitPin,
                        color: p.textPrimary,
                      ),
                      _digitKey('0'),
                      _actionKey(
                        icon: Icons.backspace_outlined,
                        onTap: _onBackspace,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _pinRow(List<String> digits) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: digits.map(_digitKey).toList(),
      );

  Widget _digitKey(String d) {
    final p = TechnicalPalette.of(context);
    return Material(
      color: p.card,
      shape: CircleBorder(side: BorderSide(color: p.hairline, width: 1)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _onDigit(d),
        child: SizedBox(
          width: 72,
          height: 72,
          child: Center(
            child: Text(
              d,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionKey({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    final p = TechnicalPalette.of(context);
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 72,
          height: 72,
          child: Center(
            child: Icon(icon, size: 26, color: color ?? p.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Prompts user to create & confirm a 4–6 digit PIN.
Future<String?> showSetupPinDialog(BuildContext context) async {
  final ctrl1 = TextEditingController();
  final ctrl2 = TextEditingController();
  String? error;
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final p = TechnicalPalette.of(ctx);
        return AlertDialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: p.hairlineStrong, width: 1),
          ),
          title: const Text(
            'Set App Lock PIN',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl1,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'New PIN (4–6 digits)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl2,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'Confirm PIN',
                  counterText: '',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final p1 = ctrl1.text.trim();
                final p2 = ctrl2.text.trim();
                if (p1.length < 4 || p1.length > 6 || int.tryParse(p1) == null) {
                  setState(() => error = 'PIN must be 4–6 digits');
                  return;
                }
                if (p1 != p2) {
                  setState(() => error = 'PINs do not match');
                  return;
                }
                Navigator.pop(ctx, p1);
              },
              child: const Text('Save PIN'),
            ),
          ],
        );
      },
    ),
  );
  ctrl1.dispose();
  ctrl2.dispose();
  return result;
}
