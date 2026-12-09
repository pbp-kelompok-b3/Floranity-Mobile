import 'package:flutter/material.dart';

import '../models/profile.dart';

const primary = Color(0xFF14532D);
const soft = Color(0xFFE9F2EC);
const ink = Color(0xFF1F2421);
const muted = Color(0xFF6B7280);
const line = Color(0xFFE5E7EB);
const danger = Color(0xFF9B2C2C);

// The web has no Material hover backgrounds. Keep keyboard focus feedback.
final webHoverOverlay = WidgetStateProperty.resolveWith<Color?>(
  (states) => states.contains(WidgetState.hovered) ? Colors.transparent : null,
);
Color webButtonHover(Color color) => Color.fromARGB(
  255,
  (color.r * 255 * .94).round(),
  (color.g * 255 * .94).round(),
  (color.b * 255 * .94).round(),
);

TextStyle heading(double size) => TextStyle(
  fontFamily: 'Doppio One',
  fontSize: size,
  height: 1.25,
  fontWeight: FontWeight.w400,
  letterSpacing: -size * .035,
  color: ink,
);
const bodyStyle = TextStyle(
  fontFamily: 'Gidole',
  fontSize: 16.8,
  height: 1.6,
  color: ink,
);
const mutedStyle = TextStyle(
  fontFamily: 'Gidole',
  fontSize: 16.8,
  height: 1.6,
  color: muted,
);
const fineStyle = TextStyle(
  fontFamily: 'Gidole',
  fontSize: 13.76,
  height: 1.55,
  color: muted,
);

class AccountButton extends StatelessWidget {
  const AccountButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.outline = false,
    this.destructive = false,
    this.busy = false,
    this.arrow = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outline, destructive, busy, arrow;
  @override
  Widget build(BuildContext context) => FilledButton(
    style:
        FilledButton.styleFrom(
          backgroundColor: outline
              ? Colors.white
              : (destructive ? danger : primary),
          foregroundColor: outline ? primary : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: outline ? line : Colors.transparent),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Gidole',
            fontSize: 16.8,
            fontWeight: FontWeight.w600,
          ),
        ).copyWith(
          overlayColor: webHoverOverlay,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            final base = outline
                ? Colors.white
                : (destructive ? danger : primary);
            return states.contains(WidgetState.hovered)
                ? webButtonHover(base)
                : base;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            final base = outline ? primary : Colors.white;
            return states.contains(WidgetState.hovered)
                ? webButtonHover(base)
                : base;
          }),
        ),
    onPressed: busy ? null : onPressed,
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        if (busy)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        Text(label),
        if (arrow) const Icon(Icons.north_east, size: 18),
      ],
    ),
  );
}

class AccountLink extends StatelessWidget {
  const AccountLink(
    this.label, {
    super.key,
    required this.onTap,
    this.color = primary,
  });
  final String label;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    widthFactor: 1,
    child: TextButton(
      onPressed: onTap,
      style:
          TextButton.styleFrom(
            foregroundColor: color,
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            minimumSize: const Size(0, 40),
            textStyle: const TextStyle(
              fontFamily: 'Gidole',
              fontSize: 15.2,
              decoration: TextDecoration.underline,
              decorationThickness: 1,
            ),
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.hovered)
                  ? Colors.transparent
                  : null,
            ),
          ),
      child: Text(label),
    ),
  );
}

class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.obscure = false,
    this.maxLines = 1,
    this.maxLength,
    this.hint,
    this.help,
    this.required = false,
    this.enabled = true,
    this.error,
    this.autofillHints,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool obscure, required, enabled;
  final int maxLines;
  final int? maxLength;
  final String? hint, help, error;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: widget.label,
            children: [
              if (widget.required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: danger),
                ),
            ],
          ),
          style: const TextStyle(fontSize: 15.2, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.obscure && !_showPassword,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          enabled: widget.enabled,
          autofillHints: widget.autofillHints,
          autocorrect: !widget.obscure,
          enableSuggestions: !widget.obscure,
          onChanged: widget.onChanged,
          validator: widget.validator,
          style: bodyStyle,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _showPassword
                        ? 'Sembunyikan password'
                        : 'Tampilkan password',
                    onPressed: widget.enabled
                        ? () => setState(() => _showPassword = !_showPassword)
                        : null,
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                  )
                : null,
            counterText: '',
            errorText: widget.error,
            errorMaxLines: 5,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 13,
            ),
            hintStyle: const TextStyle(color: muted),
            filled: true,
            hoverColor: Colors.transparent,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: primary, width: 2),
            ),
          ),
        ),
        if (widget.help != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.help!, style: fineStyle),
          ),
      ],
    ),
  );
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar(this.profile, {super.key, this.size = 112});
  final Profile profile;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: soft,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 5),
    ),
    child: ClipOval(
      child: (profile.avatarUrl ?? '').isEmpty
          ? _initials()
          : Image.network(
              profile.avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _initials(),
            ),
    ),
  );
  Widget _initials() => Center(
    child: Text(profile.initials, style: heading(35).copyWith(color: primary)),
  );
}

class AccountNotice extends StatelessWidget {
  const AccountNotice(this.text, {super.key, this.error = false});
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: error ? const Color(0xFFFCF0EF) : soft,
        border: Border(
          left: BorderSide(color: error ? danger : primary, width: 3),
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: bodyStyle.copyWith(fontSize: 14.4, color: error ? danger : ink),
      ),
    ),
  );
}

class AccountPanel extends StatelessWidget {
  const AccountPanel({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => Container(
    padding:
        padding ??
        EdgeInsets.all(MediaQuery.sizeOf(context).width <= 900 ? 24 : 40),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}
