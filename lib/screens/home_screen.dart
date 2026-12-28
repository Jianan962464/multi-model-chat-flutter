import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';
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
  // 'group:<id>' | 'office' | memberId（单独对话）
  String? _selection;
  String get _sel => _selection ?? 'group:${widget.controller.activeGroupId}';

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
    if (_sel.startsWith('group:')) return c.activeGroup.name;
    if (_sel == 'office') return '办公室 · 派活';
    return c.getEntity(_sel)?.name ?? '单独对话';
  }

  String? get _subtitle {
    final c = widget.controller;
    if (_sel.startsWith('group:')) {
      final n = c.groupMembers().length;
      return n == 0 ? '暂无启用成员' : '$n 位成员并行回复';
    }
    if (_sel == 'office') {
      final r = c.runningTaskCount;
      return r > 0 ? '$r 单执行中 · 分角色并行' : '分角色并行 · 主持汇总';
    }
    final m = c.getEntity(_sel);
    if (m == null) return null;
    final lbl = c.getEntityStatus(m.id).label;
    return lbl.isEmpty ? m.model : '${m.model} · $lbl';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    // 当前选中的成员/群聊被删除时回退当前群聊
    if (!_sel.startsWith('group:') &&
        _sel != 'office' &&
        c.getEntity(_sel) == null) {
      _selection = 'group:${c.activeGroupId}';
    }
    if (_sel.startsWith('group:') &&
        !c.groups.any((g) => 'group:${g.id}' == _sel)) {
      _selection = 'group:${c.activeGroupId}';
    }
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawerEnableOpenDragGesture: true,
      drawer: _Sidebar(
        controller: c,
        selection: _sel,
        onSelect: _select,
        onOpenSettings: () {
          Navigator.of(context).pop();
          _openSettings();
        },
      ),
      appBar: AppBar(
        centerTitle: !_sel.startsWith('group:') && _sel != 'office',
        toolbarHeight:
            (!_sel.startsWith('group:') && _sel != 'office') ? 76 : null,
        titleSpacing: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: '打开侧边栏',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: (!_sel.startsWith('group:') && _sel != 'office' &&
                c.getEntity(_sel) != null)
            // 单聊 Muse 形式：头像 + 名字放顶栏中间
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MemberAvatar(
                      member: c.getEntity(_sel)!,
                      status: c.getEntityStatus(_sel),
                      size: 40),
                  const SizedBox(height: 3),
                  Text(_title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_title, style: const TextStyle(fontSize: 17)),
                  if (_subtitle != null)
                    Text(
                      _subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.5, color: scheme.onSurfaceVariant),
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
            key: ValueKey(_sel),
            child: _sel.startsWith('group:')
                ? GroupChatView(controller: c)
                : _sel == 'office'
                    ? OfficeScreen(
                        controller: c,
                        onOpenDm: (m) => setState(() => _selection = m.id),
                      )
                    : DmView(controller: c, memberId: _sel),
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
                  Text('翰林院',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text('群贤毕至 · 单聊 · 派活',
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                children: [
                  Row(
                    children: [
                      const Expanded(child: _SidebarLabel('群聊')),
                      IconButton(
                        tooltip: '新建群聊',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        onPressed: () => _showGroupEditor(context, c,
                            onCreated: (g) => onSelect('group:${g.id}')),
                      ),
                    ],
                  ),
                  ...c.groups.map((g) {
                    final n = c.groupMembers(g).length;
                    return _NavItem(
                      icon: Icons.forum_outlined,
                      title: g.name,
                      subtitle: n == 0 ? '暂无启用成员' : '$n 位成员并行回复',
                      selected: selection == 'group:${g.id}',
                      onTap: () {
                        c.setActiveGroup(g.id);
                        onSelect('group:${g.id}');
                      },
                      trailing: IconButton(
                        tooltip: '群聊操作',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.more_horiz_rounded, size: 19),
                        onPressed: () => _showGroupActions(context, c, g),
                      ),
                    );
                  }),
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
                            : (st.label.isEmpty ? m.model : '${m.model} · ${st.label}'),
                        selected: selection == m.id,
                        onTap: () => onSelect(m.id),
                        trailing: IconButton(
                          tooltip: '单聊操作',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.more_horiz_rounded, size: 19),
                          onPressed: () => _showDmActions(context, c, m),
                        ),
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
  final Widget? trailing;

  const _NavItem({
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? scheme.surfaceContainerHighest.withValues(alpha: 0.55) : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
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
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 新建 / 编辑群聊：名称 + 成员勾选（全不勾 = 全部启用成员）。
void _showGroupEditor(BuildContext context, AppController c,
    {GroupChat? existing, ValueChanged<GroupChat>? onCreated}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final checked = <String>{
    ...(existing == null || existing.memberIds.isEmpty
        ? c.enabledMembers.map((m) => m.id)
        : existing.memberIds),
  };
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 0, 18,
              MediaQuery.of(ctx).viewInsets.bottom + 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? '新建群聊' : '群聊设置',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                    labelText: '群聊名称', hintText: '如：股票讨论 / 日常闲聊'),
              ),
              const SizedBox(height: 12),
              const Text('参与成员', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              ...c.members.map((m) {
                final sel = checked.contains(m.id);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setSheet(() {
                    if (sel) { checked.remove(m.id); } else { checked.add(m.id); }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                    child: Row(children: [
                      IosCheck(value: sel),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: const TextStyle(fontSize: 15)),
                          Text(m.enabled ? m.model : '已停用 · ${m.model}',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
                        ],
                      )),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  GroupChat? created;
                  if (existing == null) {
                    created = c.createGroup(
                        name.isEmpty ? '新群聊' : name, checked.toList());
                  } else {
                    if (name.isNotEmpty) c.renameGroup(existing.id, name);
                    c.setGroupMembers(existing.id, checked.toList());
                  }
                  Navigator.pop(ctx);
                  if (created != null) onCreated?.call(created);
                },
                child: Text(existing == null ? '创建并打开' : '保存'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _confirmClearGroupChat(
    BuildContext context, AppController c, GroupChat g) async {
  if (g.msgs.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('这个群聊还没有聊天记录')));
    return;
  }
  final ok = await showIosConfirm(context,
      title: '删除「${g.name}」的聊天记录',
      content: '将删除该群聊全部 ${g.msgs.length} 条记录，群本身保留。此操作不可恢复。确定继续？',
      confirmLabel: '删除记录');
  if (ok == true && context.mounted) {
    c.clearGroupChat(g.id);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除该群聊的聊天记录')));
  }
}

Future<void> _confirmDissolveGroup(
    BuildContext context, AppController c, GroupChat g) async {
  final last = c.groups.length <= 1;
  final ok = await showIosConfirm(context,
      title: '解散群聊「${g.name}」',
      content: last
          ? '这是最后一个群聊。解散后该群与全部记录将被删除，并自动新建一个空的默认群聊。此操作不可恢复。确定继续？'
          : '解散后该群与全部聊天记录将被删除。此操作不可恢复。确定继续？',
      confirmLabel: '解散群聊');
  if (ok == true && context.mounted) {
    c.deleteGroup(g.id);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(last ? '已解散，并新建空的默认群聊' : '已解散群聊「${g.name}」')));
  }
}

Future<void> _confirmClearDmChat(
    BuildContext context, AppController c, MemberConfig m) async {
  final list = c.getDmList(m.id);
  if (list.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('与该成员还没有单聊记录')));
    return;
  }
  final ok = await showIosConfirm(context,
      title: '删除与「${m.name}」的聊天记录',
      content: '将删除全部 ${list.length} 条单聊记录，成员本身保留。此操作不可恢复。确定继续？',
      confirmLabel: '删除记录');
  if (ok == true && context.mounted) {
    c.clearDmChat(m.id);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除该单聊的聊天记录')));
  }
}

/// 单聊操作：删除聊天记录（二次确认）。
void _showDmActions(BuildContext context, AppController c, MemberConfig m) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined,
                color: Color(0xFFFF3B30)),
            title: const Text('删除聊天记录',
                style: TextStyle(color: Color(0xFFFF3B30))),
            subtitle: const Text('只删记录，成员保留'),
            onTap: () {
              Navigator.pop(ctx);
              _confirmClearDmChat(context, c, m);
            },
          ),
        ]),
      ),
    ),
  );
}

/// 群聊操作：iOS 动作面板（替代 Material PopupMenu）。
void _showGroupActions(BuildContext context, AppController c, GroupChat g) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('重命名 / 成员'),
            onTap: () {
              Navigator.pop(ctx);
              _showGroupEditor(context, c, existing: g);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined,
                color: Color(0xFFFF3B30)),
            title: const Text('删除聊天记录',
                style: TextStyle(color: Color(0xFFFF3B30))),
            subtitle: const Text('只删记录，群保留'),
            onTap: () {
              Navigator.pop(ctx);
              _confirmClearGroupChat(context, c, g);
            },
          ),
          ListTile(
            leading: const Icon(Icons.group_off_outlined,
                color: Color(0xFFFF3B30)),
            title: const Text('解散群聊',
                style: TextStyle(color: Color(0xFFFF3B30))),
            subtitle: const Text('群与记录一并删除'),
            onTap: () {
              Navigator.pop(ctx);
              _confirmDissolveGroup(context, c, g);
            },
          ),
        ]),
      ),
    ),
  );
}
