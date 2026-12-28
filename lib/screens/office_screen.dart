import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/attachment_bar.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';

class OfficeScreen extends StatefulWidget {
  final AppController controller;
  final ValueChanged<MemberConfig> onOpenDm;

  const OfficeScreen({
    super.key,
    required this.controller,
    required this.onOpenDm,
  });

  @override
  State<OfficeScreen> createState() => _OfficeScreenState();
}

class _OfficeScreenState extends State<OfficeScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.controller.dispatchTitle);
    _contentCtrl =
        TextEditingController(text: widget.controller.dispatchContent);
  }
  final Set<String> _expandedTaskIds = {};
  final Set<String> _expandedBlockKeys = {};
  final Map<String, GlobalKey> _blockKeys = {};

  GlobalKey _keyFor(String key) =>
      _blockKeys.putIfAbsent(key, () => GlobalKey());

  String _latestKey(TaskArchive task) {
    if (task.hostSummary != null) return '${task.id}:host';
    for (final r in task.results) {
      if (r.state != MsgState.done) return '${task.id}:${r.memberId}';
    }
    if (task.results.isNotEmpty) {
      return '${task.id}:${task.results.last.memberId}';
    }
    return '${task.id}:content';
  }

  void _scrollToLatest(TaskArchive task) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _blockKeys[_latestKey(task)]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOut,
            alignment: 0.08);
      }
    });
  }

  Future<void> _attachDispatch() async {
    final picked = await pickAttachments(context);
    if (picked.isEmpty || !mounted) return;
    widget.controller.addDispatchAttachments(picked);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _openRoleEditor({RolePreset? existing}) {
    final c = widget.controller;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final definitionCtrl =
        TextEditingController(text: existing?.definition ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        Widget field(TextEditingController ctrl, String label, String hint) =>
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: ctrl,
                maxLines: null,
                decoration: InputDecoration(labelText: label, hintText: hint, isDense: true),
              ),
            );
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16,
                MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(existing == null ? '新建自定义角色' : '编辑角色',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  field(nameCtrl, '角色名称', '例如：财务审计'),
                  field(definitionCtrl, '角色定义（一段话）',
                      '一段话写清：负责什么、重点看什么、产出什么、不做什么。复制分工粘贴到这里一次搞定。'),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty ||
                            definitionCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('角色名称和定义都要填写')));
                          return;
                        }
                        final dup = c.allRoles.any(
                            (r) => r.name == name && r.id != existing?.id);
                        if (dup) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('已有同名角色，换个名称')));
                          return;
                        }
                        c.saveCustomRole(RolePreset(
                          existing?.id ?? AppHelpers.genId('role'),
                          name,
                          definitionCtrl.text.trim(),
                          isCustom: true,
                        ));
                        Navigator.pop(ctx);
                      },
                      child: const Text('保存角色'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openRoleSheet(MemberConfig member) {
    final c = widget.controller;
    final current = c.dispatchRoles[member.id] ?? kRolePresets.first.name;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16,
                MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.82),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('为 ${member.name} 选择角色',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('角色定义为一段话，会完整发给模型。',
                      style: TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor)),
                  const SizedBox(height: 10),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        ...c.allRoles.map((p) {
                          final selected = current == p.name;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                  color: selected
                                      ? Theme.of(ctx).colorScheme.primary
                                      : Colors.transparent),
                            ),
                            title: Text(p.isCustom ? '${p.name}（自定义）' : p.name,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                p.definition,
                                style: const TextStyle(fontSize: 12, height: 1.35)),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (p.isCustom)
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _openRoleEditor(existing: p);
                                    },
                                  ),
                                if (p.isCustom)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    onPressed: () {
                                      c.deleteCustomRole(p.id);
                                      Navigator.pop(ctx);
                                    },
                                  ),
                                if (selected)
                                  Icon(Icons.check_rounded,
                                      color: Theme.of(ctx).colorScheme.primary),
                              ],
                            ),
                            onTap: () {
                              c.setDispatchRole(member.id, p.name);
                              Navigator.pop(ctx);
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('新建自定义角色'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openRoleEditor();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    final c = widget.controller;
    final task = await c.submitDispatch();
    if (!mounted) return;
    if (task != null) {
      _titleCtrl.clear();
      _contentCtrl.clear();
      setState(() => _expandedTaskIds.add(task.id));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('已派发「${task.title}」，后台并行执行，可继续派下一单')));
    } else if (c.lastDispatchError.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(c.lastDispatchError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final stations = [c.host, ...c.enabledMembers];
    final selected = c.enabledMembers
        .where((m) => c.dispatchSelected[m.id] == true)
        .toList();
    final amdCount = selected.where((m) => m.providerId == 'amd').length;

    final missing = <String>[];
    if (c.dispatchTitle.trim().isEmpty) missing.add('任务标题');
    if (c.dispatchContent.trim().isEmpty && c.dispatchAttachments.isEmpty) {
      missing.add('任务内容或附件');
    }
    if (selected.isEmpty) missing.add('至少 1 位执行成员');

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
      children: [
        const SectionLabel('办公室总览'),
        // Overview stations
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.75,
                  ),
                  itemCount: stations.length,
                  itemBuilder: (context, i) {
                    final m = stations[i];
                    final st = c.getStat(m.id);
                    return InkWell(
                      onTap: () => widget.onOpenDm(m),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                MemberAvatar(
                                  member: m,
                                  status: c.getEntityStatus(m.id),
                                  size: 28,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5)),
                                      Text(m.model,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: theme.hintColor)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('今日 ${st.count} 次',
                                    style: const TextStyle(fontSize: 11.5)),
                                Text(AppHelpers.formatTime(st.lastAt),
                                    style: TextStyle(
                                        fontSize: 11.5, color: theme.hintColor)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SectionLabel('派活'),

        // Dispatch Panel
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleCtrl,
                  onChanged: (v) => c.updateDispatchDraft(title: v),
                  decoration: const InputDecoration(
                    labelText: '任务标题',
                    hintText: '例如：评估某方案的成本与风险',
                                        isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _contentCtrl,
                  minLines: 3,
                  maxLines: 6,
                  onChanged: (v) => c.updateDispatchDraft(content: v),
                  decoration: const InputDecoration(
                    labelText: '任务内容',
                    hintText: '成员只看得到这单任务，关键背景要写全。',
                                      ),
                ),
                const SizedBox(height: 8),
                PendingAttachmentsRow(
                  attachments: c.dispatchAttachments,
                  onRemove: c.removeDispatchAttachment,
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: c.dispatchAttachments.length >= 6
                          ? null
                          : _attachDispatch,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: Text(c.dispatchAttachments.isEmpty
                          ? '添加附件'
                          : '添加附件（${c.dispatchAttachments.length}/6）'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '图片/文本文件会发给每位执行成员',
                        style: TextStyle(fontSize: 12, color: theme.hintColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('执行成员与角色视角',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ...c.enabledMembers.map((m) {
                  final checked = c.dispatchSelected[m.id] == true;
                  final role = c.dispatchRoles[m.id] ?? kRolePresets.first.name;
                  return Opacity(
                    opacity: checked ? 1.0 : 0.45,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => c.toggleDispatchMember(m.id),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: IosCheck(value: checked),
                            ),
                          ),
                          MemberAvatar(member: m, status: c.getEntityStatus(m.id), size: 28),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(m.name,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          OutlinedButton(
                            onPressed: checked ? () => _openRoleSheet(m) : null,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(44, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [Text(role, style: const TextStyle(fontSize: 12.5)), const Icon(Icons.expand_more_rounded, size: 16)]),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                Text(
                  '本次调用 ${selected.length} 位 · 其中 $amdCount 位走 AMD 通道（AMD 每日 5 pts，主持汇总另计 1 次）',
                  style: TextStyle(fontSize: 12, color: theme.hintColor),
                ),
                const SizedBox(height: 10),
                Text(
                  '正在跑 ${c.runningTaskCount}/${AppController.maxConcurrentTasks} 单 · 可连续派发多单并行，互不阻塞',
                  style: TextStyle(fontSize: 12, color: theme.hintColor),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: missing.isEmpty &&
                            c.runningTaskCount < AppController.maxConcurrentTasks
                        ? _submit
                        : null,
                    child: Text(c.runningTaskCount >= AppController.maxConcurrentTasks
                        ? '已达并行上限，等一单完成'
                        : '派活给 ${selected.length} 位'),
                  ),
                ),
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '还差：${missing.join('、')}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SectionLabel('任务记录'),

        // Task Archive
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox.shrink(),
                    Text('${c.tasks.length} 条',
                        style: TextStyle(fontSize: 12, color: theme.hintColor)),
                  ],
                ),
                const SizedBox(height: 8),
                if (c.tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text('还没有派活存档。',
                          style: TextStyle(color: theme.hintColor)),
                    ),
                  )
                else
                  ...c.tasks.map((task) {
                    final expanded = _expandedTaskIds.contains(task.id);
                    final done = task.doneCount;
                    final failed = task.errorCount;
                    final pending = task.pendingCount;
                    final hs = task.hostSummary;
                    final stage = task.running
                        ? (pending > 0
                            ? '成员执行中 $done/${task.results.length}'
                            : '主持汇总中')
                        : (task.hasFailed
                            ? '已结束 · $failed 位失败${hs?.state == MsgState.error ? ' · 汇总失败' : ''}'
                            : '全部完成');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            title: Text(task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${AppHelpers.formatDateTime(task.createdAt)} · $stage'
                              '${task.attachments.isEmpty ? '' : ' · 附件 ${task.attachments.length}'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Icon(expanded
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded),
                            onTap: () {
                              setState(() {
                                if (expanded) {
                                  _expandedTaskIds.remove(task.id);
                                } else {
                                  _expandedTaskIds.add(task.id);
                                }
                              });
                              if (!expanded &&
                                  (task.running || task.hasFailed)) {
                                _scrollToLatest(task);
                              }
                            },
                          ),
                          // 常显可视化进度：不展开也能看清谁好了谁失败
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: task.progress,
                                          minHeight: 8,
                                          backgroundColor: theme
                                              .colorScheme.surfaceContainerHighest,
                                          color: task.hasFailed &&
                                                  !task.running
                                              ? const Color(0xFFFF9500)
                                              : const Color(0xFF34C759),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${(task.progress * 100).round()}%',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final r in task.results)
                                      _StatusChip(
                                          label: r.memberName,
                                          state: r.state),
                                    _StatusChip(
                                      label: '主持汇总',
                                      state: hs?.state ??
                                          (task.running
                                              ? MsgState.pending
                                              : MsgState.error),
                                      waiting: hs == null,
                                    ),
                                  ],
                                ),
                                if (!task.running && task.hasFailed) ...[
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 44,
                                    child: FilledButton.icon(
                                      onPressed: () async {
                                        final ok =
                                            await c.retryAllFailedTask(task.id);
                                        if (!ok && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                                  content: Text(
                                                      c.lastDispatchError
                                                              .isEmpty
                                                          ? '暂时无法重试'
                                                          : c.lastDispatchError)));
                                        }
                                      },
                                      icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 18),
                                      label: Text(
                                          '重试全部失败（${failed + (hs?.state == MsgState.error ? 1 : 0)}）'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (expanded)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () =>
                                              _scrollToLatest(task),
                                          style: OutlinedButton.styleFrom(
                                              minimumSize:
                                                  const Size(44, 44)),
                                          icon: const Icon(
                                              Icons.my_location_rounded,
                                              size: 17),
                                          label: const Text('跳到最新进展'),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // 最新/汇总在最上面，长任务不用翻到底
                                  if (hs != null)
                                    _TaskBlock(
                                      key: _keyFor('${task.id}:host'),
                                      title: '主持汇总裁定 · ${c.host.name}',
                                      content: hs.content,
                                      error: hs.error,
                                      state: hs.state,
                                      highlight: true,
                                      collapsible: true,
                                      expanded: _expandedBlockKeys
                                          .contains('${task.id}:host'),
                                      onToggleExpand: () => setState(() {
                                        final k = '${task.id}:host';
                                        _expandedBlockKeys.contains(k)
                                            ? _expandedBlockKeys.remove(k)
                                            : _expandedBlockKeys.add(k);
                                      }),
                                      onRetry: hs.state == MsgState.error
                                          ? () => c.retryTaskHostSummary(task.id)
                                          : null,
                                    ),
                                  ...task.results.map(
                                    (r) => _TaskBlock(
                                      key: _keyFor('${task.id}:${r.memberId}'),
                                      title: '${r.memberName} · ${r.role}',
                                      content: r.content,
                                      error: r.error,
                                      state: r.state,
                                      collapsible: true,
                                      expanded: _expandedBlockKeys.contains(
                                          '${task.id}:${r.memberId}'),
                                      onToggleExpand: () => setState(() {
                                        final k = '${task.id}:${r.memberId}';
                                        _expandedBlockKeys.contains(k)
                                            ? _expandedBlockKeys.remove(k)
                                            : _expandedBlockKeys.add(k);
                                      }),
                                      onRetry: r.state == MsgState.error
                                          ? () => c.retryTaskResult(
                                              task.id, r.memberId)
                                          : null,
                                    ),
                                  ),
                                  _TaskBlock(
                                    key: _keyFor('${task.id}:content'),
                                    title: task.attachments.isEmpty
                                        ? '任务内容'
                                        : '任务内容 · 附件 ${task.attachments.map((a) => a.name).join('、')}',
                                    content: task.content.isEmpty
                                        ? '（只发了附件）'
                                        : task.content,
                                    isPlain: true,
                                    collapsible: true,
                                    expanded: _expandedBlockKeys
                                        .contains('${task.id}:content'),
                                    onToggleExpand: () => setState(() {
                                      final k = '${task.id}:content';
                                      _expandedBlockKeys.contains(k)
                                          ? _expandedBlockKeys.remove(k)
                                          : _expandedBlockKeys.add(k);
                                    }),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                              minimumSize:
                                                  const Size(44, 44)),
                                          onPressed: () async {
                                            final ok =
                                                await c.exportTask(task);
                                            if (!ok && context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content:
                                                          Text('导出失败，请重试')));
                                            }
                                          },
                                          child: const Text('导出整轮 Markdown'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          minimumSize: const Size(44, 44),
                                          foregroundColor:
                                              const Color(0xFFFF3B30),
                                        ),
                                        onPressed: task.running
                                            ? null
                                            : () async {
                                                final ok = await showIosConfirm(
                                                    context,
                                                    title: '删除派活存档',
                                                    content:
                                                        '「${task.title}」的整轮记录将删除。确定继续？',
                                                    confirmLabel: '删除');
                                                if (ok == true) {
                                                  c.deleteTask(task.id);
                                                }
                                              },
                                        child:
                                            Text(task.running ? '执行中' : '删除'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final MsgState state;
  final bool waiting;
  const _StatusChip(
      {required this.label, required this.state, this.waiting = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, suffix) = waiting
        ? (Icons.hourglass_empty_rounded, theme.hintColor, '待汇总')
        : switch (state) {
            MsgState.done => (
                Icons.check_circle_rounded,
                const Color(0xFF34C759),
                '完成'
              ),
            MsgState.error => (
                Icons.error_rounded,
                const Color(0xFFFF3B30),
                '失败'
              ),
            MsgState.pending => (
                Icons.autorenew_rounded,
                const Color(0xFF007AFF),
                '执行中'
              ),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state == MsgState.pending && !waiting)
            const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text('$label · $suffix',
              style: const TextStyle(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _TaskBlock extends StatelessWidget {
  final String title;
  final String content;
  final String error;
  final MsgState state;
  final bool highlight;
  final bool isPlain;
  final bool collapsible;
  final bool expanded;
  final VoidCallback? onToggleExpand;
  final VoidCallback? onRetry;

  const _TaskBlock({
    super.key,
    required this.title,
    required this.content,
    this.error = '',
    this.state = MsgState.done,
    this.highlight = false,
    this.isPlain = false,
    this.collapsible = false,
    this.expanded = false,
    this.onToggleExpand,
    this.onRetry,
  });

  bool get _long =>
      collapsible && (content.length > 600 || '\n'.allMatches(content).length > 10);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showFull = !_long || expanded;
    final shown = showFull
        ? content
        : '${content.substring(0, content.length > 420 ? 420 : content.length)}…';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlight
            ? (isDark ? const Color(0xFF252014) : const Color(0xFFFFF8E8))
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight
              ? (isDark ? const Color(0xFF6B521F) : const Color(0xFFF5D487))
              : theme.dividerColor.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              if (state == MsgState.done && content.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  tooltip: '复制',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('已复制'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
            ],
          ),
          if (state == MsgState.pending)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('执行中…'),
                ],
              ),
            )
          else if (state == MsgState.error) ...[
            GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: error));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('已复制错误'), duration: Duration(seconds: 1)),
                );
              },
              child: SelectableText(error,
                  style: const TextStyle(color: Color(0xFFDC2626))),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重试这一位'),
                ),
              ),
            ],
          ] else if (isPlain)
            SelectableText(shown, style: const TextStyle(fontSize: 13.5))
          else
            MarkdownBody(data: shown, selectable: true),
          if (_long && state == MsgState.done)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 4)),
                onPressed: onToggleExpand,
                child: Text(expanded
                    ? '收起'
                    : '展开全文（${content.length} 字）'),
              ),
            ),
        ],
      ),
    );
  }
}
