import 'package:flutter/material.dart';

/// Small grey section label above a card — Muse / Google Settings style.
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Visually smaller switch that keeps a 44px tap target.
class SmallSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const SmallSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 44,
      child: Center(
        child: Transform.scale(
          scale: 0.82,
          child: Switch(value: value, onChanged: onChanged),
        ),
      ),
    );
  }
}

/// Floating rounded composer shell shared by group chat and DM.
class ComposerShell extends StatelessWidget {
  final Widget child;
  const ComposerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242526) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: 0.7,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Circular send button, 44px.
class SendButton extends StatelessWidget {
  final VoidCallback onPressed;
  const SendButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton.filled(
      onPressed: onPressed,
      tooltip: '发送',
      iconSize: 20,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        backgroundColor: theme.brightness == Brightness.dark ? Colors.white : const Color(0xFF1A1A18),
        foregroundColor: theme.brightness == Brightness.dark ? Colors.black : Colors.white,
      ),
      icon: const Icon(Icons.arrow_upward_rounded),
    );
  }
}
