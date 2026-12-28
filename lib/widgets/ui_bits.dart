import 'package:flutter/cupertino.dart';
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
      width: 52,
      height: 44,
      child: Center(
        child: CupertinoSwitch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: const Color(0xFF34C759),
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
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242526) : Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: 0.7,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.10),
            blurRadius: 32,
            offset: const Offset(0, 10),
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


/// iOS 分段控件（全软件唯一）：灰轨道 + 白色选中滑块。
class IosSegmented<T> extends StatelessWidget {
  final T value;
  final List<(T, IconData?, String)> options;
  final ValueChanged<T> onChanged;
  const IosSegmented({super.key, required this.value, required this.options, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final index = options.indexWhere((o) => o.$1 == value).clamp(0, options.length - 1);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EB),
        // 控件档圆角 14，与设置页输入框/按钮一致（外卡 24、内面板 18、控件 14、小图标 10）。
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(builder: (context, cons) {
        final w = cons.maxWidth / options.length;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: index * w, top: 0, bottom: 0, width: w,
            child: Container(
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF636366) : Colors.white,
                borderRadius: BorderRadius.circular(11),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12), blurRadius: 6, offset: const Offset(0, 2))],
              ),
            ),
          ),
          Row(children: [
            for (final o in options)
              Expanded(child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(o.$1),
                child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (o.$2 != null) ...[
                    Icon(o.$2, size: 16, color: dark ? Colors.white : const Color(0xFF1C1C1E)),
                    const SizedBox(width: 5),
                  ],
                  Flexible(child: Text(o.$3, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: o.$1 == value ? FontWeight.w600 : FontWeight.w400, color: dark ? Colors.white : const Color(0xFF1C1C1E)))),
                ])),
              )),
          ]),
        ]);
      }),
    );
  }
}

/// iOS 风格小标签（替代 Material Chip）。
class IosChip extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final VoidCallback? onTap;
  final bool selected;
  const IosChip(
      {super.key,
      required this.label,
      this.dotColor,
      this.onTap,
      this.selected = false});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? const Color(0xFF007AFF)
          : (dark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (dotColor != null) ...[
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected
                        ? Colors.white
                        : (dark ? Colors.white : const Color(0xFF1C1C1E)))),
          ]),
        ),
      ),
    );
  }
}

/// iOS 勾选圆圈（替代 Material Checkbox）。
class IosCheck extends StatelessWidget {
  final bool value;
  const IosCheck({super.key, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24, height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: value ? const Color(0xFF007AFF) : Colors.transparent,
        border: value ? null : Border.all(color: const Color(0xFFC7C7CC), width: 1.4),
      ),
      child: value ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
    );
  }
}

/// iOS 确认对话框（全软件统一，替代 AlertDialog）。
Future<bool> showIosConfirm(
  BuildContext context, {
  required String title,
  required String content,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(content)),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('取消'),
        ),
        CupertinoDialogAction(
          isDestructiveAction: destructive,
          isDefaultAction: !destructive,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
