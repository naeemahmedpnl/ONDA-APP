import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';

/// Invite code (`/invite`) — §10.2 (no reference; same style as 04).
class InviteScreen extends StatefulWidget {
  const InviteScreen({
    super.key,
    required this.onBack,
    required this.onSubmit,
    this.error,
    this.onChanged,
    this.submitting = false,
    this.initialCode = '',
  });

  final VoidCallback onBack;

  /// Called with the formatted code ("ABCD-1234") when Continue is pressed.
  final ValueChanged<String> onSubmit;

  /// Error copy from the last redeem attempt (§10.2), e.g. "We couldn't
  /// find that code." The caller clears it in [onChanged].
  final String? error;

  /// Called with the formatted text on every edit.
  final ValueChanged<String>? onChanged;

  /// Shows the Continue button's loading state.
  final bool submitting;
  final String initialCode;

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: InviteCodeFormatter.format(widget.initialCode),
  );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _complete => InviteCodeFormatter.raw(_controller.text).length == 8;

  void _submit() {
    if (_complete && !widget.submitting) widget.onSubmit(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return OndaPage(
      top: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OndaHeader(onBack: widget.onBack, logoWidth: 160),
          const SizedBox(height: 18),
          const Center(
            child: RingHero(
              outer: 132,
              ring: 120,
              ringStroke: 8,
              showDot: true,
              child: Icon(
                Icons.mail_outline_rounded,
                size: 38,
                color: Color(0xFF1A86C4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const OndaTitle(
            'Enter your invite code',
            subtitle:
                'You’ll find it in your ONDA+ invite email. Codes work once and expire after 24 hours.',
            style: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
            subtitleStyle: TextStyle(
              fontFamily: OndaText.family,
              fontSize: 16,
              height: 1.45,
              color: OndaColors.textMuted,
            ),
          ),
          const SizedBox(height: 26),
          Semantics(
            label: 'Invite code',
            textField: true,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: false,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              onChanged: widget.onChanged,
              inputFormatters: [InviteCodeFormatter()],
              style: const TextStyle(
                fontFamily: OndaText.family,
                fontSize: 20,
                height: 26 / 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: OndaColors.navy,
              ),
              decoration: InputDecoration(
                hintText: 'ABCD-1234',
                hintStyle: const TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 4,
                  color: OndaColors.textMuted,
                ),
                filled: true,
                fillColor: OndaColors.surface,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: focused ? 14 : 15,
                ),
                constraints: const BoxConstraints(minHeight: 60),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: widget.error != null
                        ? OndaColors.worse
                        : OndaColors.inputBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(
                    color: OndaColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          if (widget.error != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                widget.error!,
                style: const TextStyle(
                  fontFamily: OndaText.family,
                  fontSize: 13,
                  height: 18 / 13,
                  color: OndaColors.worse,
                ),
              ),
            ),
          ],
          const Spacer(),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Continue',
            loading: widget.submitting,
            onPressed: _complete ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Upper-cases, keeps A–Z / 0–9, max 8 characters, inserts the dash after 4.
class InviteCodeFormatter extends TextInputFormatter {
  static String raw(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static String format(String s) {
    var r = raw(s);
    if (r.length > 8) r = r.substring(0, 8);
    return r.length > 4 ? '${r.substring(0, 4)}-${r.substring(4)}' : r;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = format(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
