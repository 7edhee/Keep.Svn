import 'package:flutter/material.dart';

import '../theme.dart';

/// Rounded modal dialog matching the original design.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  List<Widget>? actions,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showDialog<T>(
    context: context,
    builder: (BuildContext context) => Dialog(
      backgroundColor: dark ? const Color(0xFF1A1C21) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: dark ? KColors.darkBorder : const Color(0x1A000000),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: dark ? Colors.white : KColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              DefaultTextStyle(
                style: TextStyle(
                  fontSize: 14,
                  color: dark ? Colors.white.withValues(alpha: 0.75) : const Color(0xFF555555),
                ),
                child: content,
              ),
              if (actions != null) ...<Widget>[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Rounded bottom sheet matching the original design.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required Widget child,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: dark ? const Color(0xFF1A1C21) : Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(26),
        topRight: Radius.circular(26),
      ),
    ),
    builder: (BuildContext context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: dark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

Widget dialogCancel(BuildContext context, VoidCallback onPressed) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return TextButton(
    onPressed: onPressed,
    child: Text(
      'Cancel',
      style: TextStyle(
        fontSize: 12,
        color: dark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF666666),
      ),
    ),
  );
}

Widget dialogPrimary(BuildContext context, String label, VoidCallback onPressed,
    {Color? background}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: background ?? (dark ? Colors.white : KColors.ink),
      foregroundColor: background == null
          ? (dark ? KColors.ink : Colors.white)
          : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
  );
}

Future<String?> showTextDialog(
  BuildContext context, {
  required String title,
  String value = '',
  String hint = '',
  bool multiline = false,
}) async {
  final ctrl = TextEditingController(text: value);
  final result = await showAppDialog<String>(
    context: context,
    title: title,
    content: TextField(
      controller: ctrl,
      autofocus: true,
      maxLines: multiline ? 4 : 1,
      decoration: InputDecoration(
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onSubmitted: (_) => Navigator.pop(context, ctrl.text),
    ),
    actions: <Widget>[
      dialogCancel(context, () => Navigator.pop(context)),
      dialogPrimary(context, 'Save', () => Navigator.pop(context, ctrl.text)),
    ],
  );
  ctrl.dispose();
  return result;
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final ok = await showAppDialog<bool>(
    context: context,
    title: title,
    content: Text(message),
    actions: <Widget>[
      dialogCancel(context, () => Navigator.pop(context, false)),
      dialogPrimary(
        context,
        confirmLabel,
        () => Navigator.pop(context, true),
        background: KColors.accent,
      ),
    ],
  );
  return ok ?? false;
}
