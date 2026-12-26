import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Set<String> _expandedProviders = {};
  final Set<String> _revealedKeys = {};
  final Set<String> _editingKeys = {};
  final Map<String, TextEditingController> _keyCtrls = {};
  final Map<String, TextEditingController> _baseCtrls = {};
  final Set<String> _testingProviders = {};
  final Set<String> _fetchingModels = {};

  TextEditingController _keyCtrl(String pid) =>
      _keyCtrls.putIfAbsent(pid, () => TextEditingController());

  TextEditingController _baseCtrl(ProviderConfig p) =>
      _baseCtrls.putIfAbsent(p.id, () => TextEditingController(text: p.baseUrl));

  @override
  void dispose() {
    for (final c in _keyCtrls.values) {
      c.dispose();
    }
    for (final c in _baseCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchModels(String pid) async {
    final c = widget.controller;
    final name = c.providers[pid]?.name ?? pid;
    setState(() => _fetchingModels.add(pid));
    final err = await c.refreshProviderModels(pid);
    if (!mounted) return;
    setState(() => _fetchingModels.remove(pid));
    final count = c.fetchedModels[pid]?.length ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err == null ? '$name 已拉取 $count 个模型' : '拉取失败：$err'),
      ),
    );
  }

  void _openModelSheet(MemberConfig member) {
    final c = widget.controller;
    final pid = member.providerId;
    final searchCtrl = TextEditingController();
    final customCtrl = TextEditingController(
      text: c.getModelOptions(pid).contains(member.model) ? '' : member.model,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        bool sheetLoading = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final allOptions = c.getModelOptions(pid);
            final q = searchCtrl.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? allOptions
                : allOptions.where((id) => id.toLowerCase().contains(q)).toList();
            final onlineCount = c.fetchedModels[pid]?.length ?? 0;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 14,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '选择 ${member.name} 模型',
                                  style: const TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  onlineCount > 0
                                      ? '已在线同步 $onlineCount 个免费模型（OpenRouter 仅显示免费）'
                                      : '当前显示内置预设，可点右侧刷新拉取全部',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Theme.of(ctx).hintColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: '在线刷新模型列表',
                            onPressed: sheetLoading
                                ? null
                                : () async {
                                    setSheetState(() => sheetLoading = true);
                                    final err = await c.refreshProviderModels(pid);
                                    if (!ctx.mounted) return;
                                    setSheetState(() => sheetLoading = false);
                                    final n = c.fetchedModels[pid]?.length ?? 0;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            err == null ? '已拉取 $n 个模型' : '拉取失败：$err'),
                                      ),
                                    );
                                  },
                            icon: sheetLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: InputDecoration(
                          hintText: '搜索模型 ID（如 qwen / deepseek / glm）',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: searchCtrl.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18),
                                  onPressed: () {
                                    searchCtrl.clear();
                                    setSheetState(() {});
                                  },
                                ),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  '没有匹配的模型',
                                  style: TextStyle(color: Theme.of(ctx).hintColor),
                                ),
                              )
                            : ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final mId = filtered[i];
                                  final sel = member.model == mId;
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      mId,
                                      style: const TextStyle(
                                          fontFamily: 'monospace', fontSize: 13),
                                    ),
                                    trailing: sel
                                        ? Icon(Icons.check_rounded,
                                            color: Theme.of(ctx).colorScheme.primary)
                                        : null,
                                    onTap: () {
                                      c.setMemberModel(member.id, mId);
                                      Navigator.pop(ctx);
                                    },
                                  );
                                },
                              ),
                      ),
                      const Divider(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: customCtrl,
                              decoration: const InputDecoration(
                                labelText: '自定义模型 ID',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 44,
                            child: FilledButton(
                              onPressed: () {
                                final v = customCtrl.text.trim();
                                if (v.isEmpty) return;
                                c.setMemberModel(member.id, v);
                                Navigator.pop(ctx);
                              },
                              child: const Text('确定'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }


  Future<void> _confirmDeleteMember(MemberConfig m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('删除成员「${m.name}」'),
        content: const Text('将删除该成员及其单聊记录，群聊历史保留。确定继续？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.controller.deleteMember(m.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已删除成员「${m.name}」')));
    }
  }

  /// 添加 / 编辑成员（底部面板）。existing 为空 = 新增。
  void _openMemberEditor({MemberConfig? existing}) {
    final c = widget.controller;
    final isNew = existing == null;
    final isHost = existing?.isHost ?? false;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final modelCtrl = TextEditingController(text: existing?.model ?? '');
    final baseCtrl =
        TextEditingController(text: existing?.customBaseUrl ?? '');
    final keyCtrl =
        TextEditingController(text: existing?.independentKey ?? '');
    String providerId = existing?.providerId ?? 'amd';
    int colorValue = existing?.colorValue ?? 0xFF0EA5E9;
    const palette = [
      0xFF0EA5E9, 0xFF3B82F6, 0xFF6366F1, 0xFF8B5CF6, 0xFFEC4899,
      0xFFEF4444, 0xFFF97316, 0xFFD97706, 0xFF16A34A, 0xFF10B981,
      0xFF14B8A6, 0xFF64748B,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final presets = providerId == 'custom'
                ? const <String>[]
                : c.getModelOptions(providerId);
            String? validate() {
              if (nameCtrl.text.trim().isEmpty) return '请填写成员名称';
              if (modelCtrl.text.trim().isEmpty) return '请填写模型 ID';
              if (providerId == 'custom') {
                final b = baseCtrl.text.trim();
                if (!b.startsWith('http')) {
                  return '自定义接口需填写 Base URL（https://…/v1）';
                }
                if (keyCtrl.text.trim().isEmpty) {
                  return '自定义接口需填写该成员的 API Key';
                }
              }
              return null;
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    18, 0, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(isNew ? '添加成员' : '编辑成员',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: '名称', hintText: '如 Kimi / 我的模型'),
                      ),
                      const SizedBox(height: 12),
                      if (!isHost) ...[
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 'amd', label: Text('AMD')),
                            ButtonSegment(
                                value: 'openrouter', label: Text('OpenRouter')),
                            ButtonSegment(value: 'custom', label: Text('自定义')),
                          ],
                          selected: {providerId},
                          onSelectionChanged: (sel) => setSheetState(() {
                            providerId = sel.first;
                            if (providerId != 'custom' &&
                                modelCtrl.text.trim().isEmpty) {
                              modelCtrl.text =
                                  c.providers[providerId]!.modelPresets.first;
                            }
                          }),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: modelCtrl,
                        decoration: InputDecoration(
                          labelText: '模型 ID',
                          hintText: providerId == 'openrouter'
                              ? 'openrouter/free'
                              : '如 GLM-5.3-Flash',
                        ),
                      ),
                      if (presets.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: presets
                              .take(6)
                              .map((p) => ActionChip(
                                    label: Text(p,
                                        style: const TextStyle(fontSize: 11.5)),
                                        visualDensity: VisualDensity.compact,
                                    onPressed: () =>
                                        setSheetState(() => modelCtrl.text = p),
                                  ))
                              .toList(),
                        ),
                      ],
                      if (providerId == 'custom') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: baseCtrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Base URL（OpenAI 兼容）',
                            hintText: 'https://api.example.com/v1',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: keyCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: providerId == 'custom'
                              ? 'API Key（该成员专用）'
                              : '独立 Key（可选，留空共用通道 Key）',
                          hintText: '仅存本机',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('头像颜色',
                          style: TextStyle(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: palette.map((v) {
                          final sel = v == colorValue;
                          return InkWell(
                            onTap: () => setSheetState(() => colorValue = v),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(v),
                                shape: BoxShape.circle,
                                border: sel
                                    ? Border.all(
                                        color: theme.colorScheme.onSurface,
                                        width: 2.4)
                                    : null,
                              ),
                              child: sel
                                  ? const Icon(Icons.check_rounded,
                                      size: 17, color: Colors.white)
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () {
                          final err = validate();
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(err)));
                            return;
                          }
                          if (isNew) {
                            c.addMember(
                              name: nameCtrl.text,
                              providerId: providerId,
                              model: modelCtrl.text,
                              customBaseUrl: baseCtrl.text,
                              independentKey: keyCtrl.text,
                              colorValue: colorValue,
                            );
                          } else {
                            c.updateMember(
                              existing.id,
                              name: nameCtrl.text,
                              providerId: providerId,
                              model: modelCtrl.text,
                              customBaseUrl: baseCtrl.text,
                              independentKey: keyCtrl.text,
                              colorValue: colorValue,
                            );
                          }
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(isNew
                                      ? '已添加成员「${nameCtrl.text.trim()}」'
                                      : '已保存成员修改')));
                        },
                        child: Text(isNew ? '添加' : '保存'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmClearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空聊天记录'),
        content: const Text('将清空全部群聊与单聊记录（保留 API Key 与派活存档）。确定继续？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.controller.clearAllChats();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已清空聊天记录')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    Widget groupCard(List<Widget> children) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1F20) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.55),
                width: 0.7),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        );
    Widget hairline({double indent = 58}) => Divider(
        height: 0.7, thickness: 0.7, indent: indent,
        color: scheme.outlineVariant.withValues(alpha: 0.5));
    Widget sectionTitle(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(6, 26, 6, 10),
          child: Text(t,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: scheme.onSurfaceVariant)),
        );
    Widget iconTile(IconData icon, Color color) => Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, size: 18, color: Colors.white),
        );
    Widget navRow({
      required Widget leading,
      required String title,
      String? subtitle,
      Widget? trailing,
      VoidCallback? onTap,
      Color? titleColor,
    }) =>
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: titleColor ?? scheme.onSurface)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5, color: scheme.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ]),
          ),
        );

    return Scaffold(
      body: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          return CustomScrollView(
            slivers: [
              SliverAppBar.large(
                title: const Text('设置',
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5)),
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
                sliver: SliverList.list(children: [
                  sectionTitle('数据'),
                  groupCard([
                    navRow(
                      leading: iconTile(Icons.ios_share_rounded, const Color(0xFF0B57D0)),
                      title: '导出聊天记录',
                      subtitle: '全部群聊与单聊 · Markdown',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: () => c.exportAllChats(),
                    ),
                    hairline(),
                    navRow(
                      leading: iconTile(Icons.delete_sweep_outlined, const Color(0xFFDC2626)),
                      title: '清空记录',
                      subtitle: '保留 Key、成员与派活存档',
                      titleColor: const Color(0xFFDC2626),
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: _confirmClearAll,
                    ),
                  ]),
                  sectionTitle('外观'),
                  _IosSegmented<ThemeMode>(
                    value: c.themeMode,
                    options: const [
                      (ThemeMode.system, Icons.brightness_auto_outlined, '跟随系统'),
                      (ThemeMode.light, Icons.light_mode_outlined, '浅色'),
                      (ThemeMode.dark, Icons.dark_mode_outlined, '深色'),
                    ],
                    onChanged: c.setThemeMode,
                  ),
                  sectionTitle('成员管理'),
                  groupCard([
                    _MemberRow(
                      avatar: MemberAvatar(member: c.host, status: c.getEntityStatus('host'), size: 36),
                      title: '主持汇总（${c.host.name}）',
                      subtitle: '群发后自动总结 · ${c.host.model}',
                      onSubtitleTap: () => _openModelSheet(c.host),
                      value: c.hostSummaryEnabled,
                      onChanged: c.setHostSummaryEnabled,
                      onEdit: () => _openMemberEditor(existing: c.host),
                    ),
                    for (final m in c.members) ...[
                      hairline(indent: 66),
                      Opacity(
                        opacity: m.enabled ? 1.0 : 0.45,
                        child: _MemberRow(
                          avatar: MemberAvatar(member: m, status: c.getEntityStatus(m.id), size: 36),
                          title: m.name,
                          subtitle: c.getEntityStatus(m.id).label.isEmpty ? '${m.providerLabel} · ${m.model}' : '${m.providerLabel} · ${m.model} · ${c.getEntityStatus(m.id).label}',
                          onSubtitleTap: () => _openModelSheet(m),
                          value: m.enabled,
                          onChanged: (v) => c.setMemberEnabled(m.id, v),
                          onEdit: () => _openMemberEditor(existing: m),
                          onDelete: () => _confirmDeleteMember(m),
                        ),
                      ),
                    ],
                    hairline(indent: 66),
                    navRow(
                      leading: iconTile(Icons.person_add_alt_1_outlined, const Color(0xFF16A34A)),
                      title: '添加成员',
                      subtitle: 'AMD / OpenRouter / 自定义接口',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: () => _openMemberEditor(),
                    ),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Text(
                      '内置成员可停用或删除（主持不可删）；删除成员会同步清理其单聊记录与各群聊勾选。',
                      style: TextStyle(
                          fontSize: 12, height: 1.5, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  sectionTitle('Key 与模型'),
                  groupCard([
                    for (var i = 0; i < c.providers.values.length; i++) ...[
                      if (i > 0) hairline(indent: 66),
                      _providerSection(c.providers.values.elementAt(i)),
                    ],
                  ]),
                  sectionTitle('说明'),
                  groupCard([
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              _LegendDot(MemberStatus.green, '成功'),
                              _LegendDot(MemberStatus.yellow, '已填未测'),
                              _LegendDot(MemberStatus.gray, '未填 Key'),
                              _LegendDot(MemberStatus.red, '调用报错'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'AMD Token Factory：共用一把 rc- Key，新用户活动期每日 5 pts（北京时间 0 点重置，活动期至 2027-01-07，仅限个人试用/开发）。\n'
                            'OpenRouter：openrouter/free 为免费随机路由，偶有空回复或波动属正常。\n'
                            'Key 安全提醒：所有 Key 仅存本机存储，请勿分享含完整 Key 的截图。',
                            style: TextStyle(
                                fontSize: 12.5,
                                height: 1.6,
                                color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  Center(
                    child: Text('翰林院 · v1.6.3',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant)),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text('设置精致化 · 多群聊 · 派活多单并行 · 固定签名可覆盖安装',
                        style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _providerSection(ProviderConfig p) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expanded = _expandedProviders.contains(p.id);
    final st = c.getProviderStatus(p.id);
    final hasKey = p.apiKey.trim().isNotEmpty;
    final editing = !hasKey || _editingKeys.contains(p.id);
    final revealed = _revealedKeys.contains(p.id);
    final testing = _testingProviders.contains(p.id);
    final fetching = _fetchingModels.contains(p.id);
    final onlineCount = c.fetchedModels[p.id]?.length ?? 0;
    final related = [
      if (c.host.providerId == p.id) c.host,
      ...c.members.where((m) => m.providerId == p.id),
    ];
    return Column(
      children: [
        InkWell(
          onTap: () => setState(() {
            if (expanded) {
              _expandedProviders.remove(p.id);
            } else {
              _expandedProviders.add(p.id);
            }
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                    color: p.badgeColor,
                    borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text(p.shortName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(color: st.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 7),
                      Text(p.name,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 2),
                    Text(
                      related.isEmpty ? st.label : (st.label.isEmpty ? related.first.model : '${st.label} · ${related.first.model}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.expand_more_rounded, color: scheme.outline),
              ),
            ]),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: fetching ? null : () => _fetchModels(p.id),
                  icon: fetching
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(fetching
                      ? '正在拉取模型列表…'
                      : (onlineCount > 0
                          ? '在线刷新模型列表（已同步 $onlineCount 个）'
                          : '在线拉取模型列表')),
                ),
                const SizedBox(height: 8),
                ...related.map((ent) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: OutlinedButton(
                        onPressed: () => _openModelSheet(ent),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${ent.name}${ent.isHost ? "（主持）" : ""}'),
                            Flexible(
                              child: Text(ent.model,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 6),
                if (editing) ...[
                  TextField(
                    controller: _keyCtrl(p.id),
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: p.keyPlaceholder,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  Builder(builder: (_) {
                    final val = _keyCtrl(p.id).text.trim();
                    if (val.length < 4) return const SizedBox(height: 4);
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('末 4 位预览：••••${val.substring(val.length - 4)}',
                          style: TextStyle(fontSize: 12, color: theme.hintColor)),
                    );
                  }),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Text(
                          revealed ? p.apiKey : AppHelpers.maskKey(p.apiKey),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: Icon(revealed ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() {
                          if (revealed) { _revealedKeys.remove(p.id); } else { _revealedKeys.add(p.id); }
                        }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: p.apiKey));
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('已复制 Key')));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => setState(() {
                          _editingKeys.add(p.id);
                          _keyCtrl(p.id).clear();
                        }),
                      ),
                    ]),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: _baseCtrl(p),
                  decoration: const InputDecoration(labelText: 'Base URL（一般保持默认）'),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        c.saveProvider(p.id,
                            newKey: editing ? _keyCtrl(p.id).text : null,
                            newBaseUrl: _baseCtrl(p).text);
                        _editingKeys.remove(p.id);
                        _revealedKeys.remove(p.id);
                        _keyCtrl(p.id).clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已保存')));
                      },
                      child: const Text('保存'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: testing
                          ? null
                          : () async {
                              setState(() => _testingProviders.add(p.id));
                              final err = await c.testProvider(p.id);
                              if (mounted) {
                                setState(() => _testingProviders.remove(p.id));
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(err == null
                                      ? '${p.name} 连接成功'
                                      : '测试失败：$err'),
                                ));
                              }
                            },
                      child: Text(testing ? '测试中…' : '测试连接'),
                    ),
                  ),
                ]),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => launchUrl(Uri.parse(p.keyLink),
                          mode: LaunchMode.externalApplication),
                      child: const Text('拿 Key ↗', style: TextStyle(fontSize: 12.5)),
                    ),
                    if (hasKey)
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
                        onPressed: () => c.deleteProviderKey(p.id),
                        child: const Text('删除 Key', style: TextStyle(fontSize: 12.5)),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final MemberStatus status;
  final String text;
  const _LegendDot(this.status, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: status.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 12.5)),
      ],
    );
  }
}


class _MemberRow extends StatelessWidget {
  final Widget avatar;
  final String title;
  final String subtitle;
  final VoidCallback? onSubtitleTap;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _MemberRow({
    required this.avatar,
    required this.title,
    required this.subtitle,
    this.onSubtitleTap,
    required this.value,
    required this.onChanged,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                const SizedBox(height: 1),
                InkWell(
                  onTap: onSubtitleTap,
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: '编辑成员',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 18),
              onPressed: onEdit,
            ),
          if (onDelete != null)
            IconButton(
              tooltip: '删除成员',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              color: const Color(0xFFDC2626),
              onPressed: onDelete,
            ),
          SmallSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

// iOS 风格分段控件：浅灰轨道 + 白色选中滑块（柔和阴影），深色模式深灰轨道
class _IosSegmented<T> extends StatelessWidget {
  final T value;
  final List<(T, IconData, String)> options;
  final ValueChanged<T> onChanged;
  const _IosSegmented({required this.value, required this.options, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final index = options.indexWhere((o) => o.$1 == value).clamp(0, options.length - 1);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EB),
        borderRadius: BorderRadius.circular(12),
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
                borderRadius: BorderRadius.circular(9),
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
                  Icon(o.$2, size: 16, color: dark ? Colors.white : const Color(0xFF1C1C1E)),
                  const SizedBox(width: 5),
                  Text(o.$3, style: TextStyle(fontSize: 14, fontWeight: o.$1 == value ? FontWeight.w600 : FontWeight.w400, color: dark ? Colors.white : const Color(0xFF1C1C1E))),
                ])),
              )),
          ]),
        ]);
      }),
    );
  }
}
