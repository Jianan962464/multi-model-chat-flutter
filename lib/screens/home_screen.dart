import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';
import 'chat_view.dart';
import 'dm_screen.dart';
import 'office_screen.dart';
import 'settings_screen.dart';

/// 首页：侧边栏导航（借鉴 Muse）——群聊 / 各成员单独对话 / 办公室派活
/// 都在侧边栏切换，主区只显示当前会话。汉堡按钮或左缘右滑呼出。
class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 'group' | 'office' | memberId（单独对话）
  String _selection = 'group';

  void _select(String sel) {
    setState(() => _selection = sel);
    Navigator.of(context).pop(); // 关闭侧边栏
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  String get _title {
    final c = widget.controller;
    if (_selection == 'group') return '群聊';
    if (_selection == 'office') return '办公室 · 派活';
    return c.getEntity(_selection)?.name ?? '单独对话';
  }

  String? get _subtitle {
    final c = widget.controller;
    if (_selection == 'group') {
      final n = c.enabledMembers.length;
      return n == 0 ? '暂无启用成员' : '$n 位成员并行回复';
    }
    if (_selection == 'office') return '分角色并行 · 主持汇总';
    final m = c.getEntity(_selection);
    if (m == null) return null;
    return '${m.model} · ${c.getEntityStatus(m.id).label}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    // 当前选中的成员被删除时回退群聊
    if (_selection != 'group' &&
        _selection != 'office' &&
        c.getEntity(_selection) == null) {
      _selection = 'group';
    }
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawerEnableOpenDragGesture: true,
      drawer: _Sidebar(
        controller: c,
        selection: _selection,
        onSelect: _select,
        onOpenSettings: () {
          Navigator.of(context).pop();
          _openSettings();
        },
      ),
      appBar: AppBar(
        titleSpacing: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: '打开侧边栏',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_title, style: const TextStyle(fontSize: 17)),
            if (_subtitle != null)
              Text(
                _subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _openSettings,
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                      begin: const Offset(0.015, 0), end: Offset.zero)
                  .animate(anim),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(_selection),
            child: switch (_selection) {
              'group' => GroupChatView(controller: c),
              'office' => OfficeScreen(
                  controller: c,
                  onOpenDm: (m) => setState(() => _selection = m.id),
                ),
              _ => DmView(controller: c, memberId: _selection),
            },
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final AppController controller;
  final String selection;
  final ValueChanged<String> onSelect;
  final VoidCallback onOpenSettings;

  const _Sidebar({
    required this.controller,
    required this.selection,
    required this.onSelect,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dmMembers = [c.host, ...c.members];

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82 > 320
          ? 320
          : MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('奈雪议事厅',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text('多模型群聊 · 单聊 · 派活',
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                children: [
                  _NavItem(
                    icon: Icons.forum_outlined,
                    title: '群聊',
                    subtitle: c.enabledMembers.isEmpty
                        ? '暂无启用成员'
                        : '${c.enabledMembers.length} 位成员并行回复',
                    selected: selection == 'group',
                    onTap: () => onSelect('group'),
                  ),
                  const _SidebarLabel('单独对话'),
                  ...dmMembers.map((m) {
                    final st = c.getEntityStatus(m.id);
                    final disabled = !m.isHost && !m.enabled;
                    return Opacity(
                      opacity: disabled ? 0.45 : 1,
                      child: _NavItem(
                        leading: MemberAvatar(member: m, status: st, size: 34),
                        title: m.isHost ? '${m.name} · 主持' : m.name,
                        subtitle: disabled
                            ? '已停用 · ${m.model}'
                            : '${m.model} · ${st.label}',
                        selected: selection == m.id,
                        onTap: () => onSelect(m.id),
                      ),
                    );
                  }),
                  const _SidebarLabel('工作'),
                  _NavItem(
                    icon: Icons.assignment_outlined,
                    title: '办公室 · 派活',
                    subtitle: '分角色并行 · 主持汇总存档',
                    selected: selection == 'office',
                    onTap: () => onSelect('office'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              child: _NavItem(
                icon: Icons.settings_outlined,
                title: '设置',
                subtitle: '成员增删 · Key 与模型 · 外观',
                selected: false,
                onTap: onOpenSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarLabel extends StatelessWidget {
  final String text;
  const _SidebarLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? scheme.surfaceContainerHighest.withValues(alpha: 0.55) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  height: 34,
                  child: leading ??
                      Icon(icon,
                          size: 21,
                          color: selected
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
