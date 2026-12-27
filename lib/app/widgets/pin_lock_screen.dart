import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pmpp/core/l10n_calendar/app_date_formatter.dart';
import 'package:pmpp/core/l10n_calendar/app_localizations.dart';
import 'package:pmpp/core/theme/app_theme.dart';

/// iPhone-style passcode keypad screen supporting unlock verification or setup.
/// Verification runs exclusively against salted SHA-256 hashes via [onVerify].
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({
    super.key,
    required this.title,
    required this.onPinCompleted,
    this.onCancel,
    this.pinLength = 4,
  });

  final String title;

  /// Returns `true` if accepted; `false` triggers an error feedback & reset.
  final Future<bool> Function(String pin) onPinCompleted;
  final VoidCallback? onCancel;
  final int pinLength;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _entered = '';
  bool _hasError = false;
  bool _busy = false;

  Future<void> _onDigit(String digit) async {
    if (_busy || _entered.length >= widget.pinLength) return;
    setState(() {
      _hasError = false;
      _entered += digit;
    });

    if (_entered.length == widget.pinLength) {
      _busy = true;
      final accepted = await widget.onPinCompleted(_entered);
      if (!mounted) return;
      if (!accepted) {
        setState(() {
          _entered = '';
          _hasError = true;
          _busy = false;
        });
      } else {
        setState(() => _busy = false);
      }
    }
  }

  void _onBackspace() {
    if (_busy || _entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _hasError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = Theme.of(context).brightness;
    final textColor = AppTheme.primaryText(b);
    final accent = AppTheme.accent(b);

    return Scaffold(
      backgroundColor: AppTheme.background(b),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.onCancel != null)
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: CupertinoButton(
                  onPressed: widget.onCancel,
                  child: Text(l10n.cancel),
                ),
              )
            else
              const SizedBox(height: 24),
            const Spacer(),
            Icon(
              CupertinoIcons.lock_shield_fill,
              size: 42,
              color: accent,
            ),
            const SizedBox(height: 16),
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            const SizedBox(height: 20),

            // Passcode dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.pinLength, (i) {
                final filled = i < _entered.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? (_hasError ? Colors.redAccent : accent)
                        : Colors.transparent,
                    border: Border.all(
                      color: _hasError
                          ? Colors.redAccent
                          : textColor.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 20,
              child: _hasError
                  ? Text(
                      l10n.wrongPinError,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 20),

            // Circular iOS Keypad (always LTR digit layout)
            Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                width: 270,
                child: Column(
                  children: [
                    _keypadRow(['1', '2', '3'], l10n.lang, b),
                    const SizedBox(height: 14),
                    _keypadRow(['4', '5', '6'], l10n.lang, b),
                    const SizedBox(height: 14),
                    _keypadRow(['7', '8', '9'], l10n.lang, b),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 72, height: 72),
                        _DigitKey(
                          digit: '0',
                          displayDigit:
                              AppDateFormatter.localizeDigits('0', l10n.lang),
                          brightness: b,
                          onTap: () => _onDigit('0'),
                        ),
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: IconButton(
                            onPressed: _onBackspace,
                            icon: Icon(
                              CupertinoIcons.delete_left,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _keypadRow(List<String> digits, String lang, Brightness b) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: digits
          .map(
            (d) => _DigitKey(
              digit: d,
              displayDigit: AppDateFormatter.localizeDigits(d, lang),
              brightness: b,
              onTap: () => _onDigit(d),
            ),
          )
          .toList(),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.displayDigit,
    required this.brightness,
    required this.onTap,
  });

  final String digit;
  final String displayDigit;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface(brightness),
      shape: CircleBorder(
        side: BorderSide(color: AppTheme.hairline(brightness), width: 0.6),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 72,
          height: 72,
          child: Center(
            child: Text(
              displayDigit,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w400,
                color: AppTheme.primaryText(brightness),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
