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
  String? _expandedProviderId;
  (String, String, String)? _draftPreset;

  void _openModelSheet(MemberConfig member) {
    final c = widget.controller;
    final pid = member.providerId;
    if (pid == 'custom' || !c.providers.containsKey(pid)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('自定义接口成员请点编辑按钮改模型 ID')));
      return;
    }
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
                                      ? '已在线同步 $onlineCount 个模型${pid == 'openrouter' ? '（OpenRouter 仅显示免费）' : ''}'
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
    final ok = await showIosConfirm(context,
        title: '删除成员「${m.name}」',
        content: '将删除该成员及其单聊记录，群聊历史保留。确定继续？',
        confirmLabel: '删除');
    if (ok == true && mounted) {
      widget.controller.deleteMember(m.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已删除成员「${m.name}」')));
    }
  }

  Future<void> _confirmDeleteProvider(ProviderConfig p) async {
    final c = widget.controller;
    final used = c.members.where((m) => m.providerId == p.id).length +
        (c.host.providerId == p.id ? 1 : 0);
    final ok = await showIosConfirm(context,
        title: '删除供应商「${p.name}」',
        content: used > 0
            ? '将删除整个供应商（不是只删 Key）。有 $used 位成员正在使用它，删除后这些成员将切到剩余的供应商，没有剩余则需重新选择。之后可从「添加供应商」的预置里重新添加。确定继续？'
            : '将删除整个供应商（不是只删 Key）。之后可从「添加供应商」的预置里重新添加。确定继续？',
        confirmLabel: '删除');
    if (ok == true && mounted) {
      c.deleteProvider(p.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已删除供应商「${p.name}」')));
    }
  }

  /// 添加供应商：先选常用预置，然后在设置页折叠卡内展开编辑（不跳整页）。
  void _openProviderEditor() {
    const presets = <(String, String, String)>[
      ('dl.new', 'https://api.dl.new/v1', 'deepseek/deepseek-v4.1-flash-1214'),
      ('DeepSeek 官方', 'https://api.deepseek.com/v1', 'deepseek-chat'),
      ('GLM 智谱', 'https://open.bigmodel.cn/api/paas/v4', 'glm-4-flash'),
      ('Kimi 月之暗面', 'https://api.moonshot.cn/v1', 'moonshot-v1-8k'),
      ('OpenRouter', 'https://openrouter.ai/api/v1', 'openrouter/free'),
      ('Groq', 'https://api.groq.com/openai/v1', 'llama-3.3-70b-versatile'),
      ('SiliconFlow 硅基流动', 'https://api.siliconflow.cn/v1',
          'deepseek-ai/DeepSeek-V3'),
      ('AMD', 'https://developer.amd.com.cn/radeon/api/v1', 'Qwen3.8-27B'),
    ];
    void openDraft(String name, String baseUrl, String model) {
      Navigator.pop(context);
      setState(() {
        _draftPreset = (name, baseUrl, model);
        _expandedProviderId = '__draft__';
      });
    }

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('添加供应商',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('选一个常用供应商，在下方展开填 Key，可先测试连接再保存；也可以完全自定义。',
                  style:
                      TextStyle(fontSize: 12.5, color: Theme.of(ctx).hintColor)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in presets)
                    IosChip(
                      label: preset.$1,
                      onTap: () => openDraft(preset.$1, preset.$2, preset.$3),
                    ),
                  IosChip(
                    label: '完全自定义',
                    onTap: () => openDraft('', '', ''),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 添加 / 编辑成员（底部面板）。existing 为空 = 新增。
  void _openMemberEditor({MemberConfig? existing}) {
    final c = widget.controller;
    final isNew = existing == null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final modelCtrl = TextEditingController(text: existing?.model ?? '');
    final baseCtrl =
        TextEditingController(text: existing?.customBaseUrl ?? '');
    final keyCtrl =
        TextEditingController(text: existing?.independentKey ?? '');
    String providerId = existing?.providerId ??
        (c.providers.isNotEmpty ? c.providers.keys.first : 'custom');
    if (providerId != 'custom' && !c.providers.containsKey(providerId)) {
      providerId = c.providers.isNotEmpty ? c.providers.keys.first : 'custom';
    }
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
                      ...[
                        Text('供应商',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final p in c.providers.values)
                              IosChip(
                                label: p.isCustom
                                    ? p.name
                                    : (p.id == 'amd' ? 'AMD' : p.name),
                                dotColor: p.badgeColor,
                                selected: providerId == p.id,
                                onTap: () => setSheetState(() {
                                  if (providerId != p.id) {
                                    providerId = p.id;
                                    if (p.modelPresets.isNotEmpty) {
                                      modelCtrl.text = p.modelPresets.first;
                                    }
                                  }
                                }),
                              ),
                            IosChip(
                              label: '自定义接口',
                              selected: providerId == 'custom',
                              onTap: () =>
                                  setSheetState(() => providerId = 'custom'),
                            ),
                          ],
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
                              .map((p) => IosChip(
                                    label: p,
                                    onTap: () =>
                                        setSheetState(() => modelCtrl.text = p),
                                  ))
                              .toList(),
                        ),
                      ],
                      if (providerId == 'custom') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: baseCtrl,
                          keyboardType: TextInputType.text,
                          decoration: const InputDecoration(
                            labelText: 'Base URL（OpenAI 兼容）',
                            hintText: 'https://api.example.com/v1',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _PlainKeyField(
                        controller: keyCtrl,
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
    final ok = await showIosConfirm(context,
        title: '清空聊天记录',
        content: '将清空全部群聊与单聊记录（保留 API Key 与派活存档）。确定继续？',
        confirmLabel: '清空');
    if (ok == true) {
      widget.controller.clearAllChats();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已清空聊天记录')));
      }
    }
  }

  Future<void> _exportBackup() async {
    final ok = await showIosConfirm(context,
        title: '导出全部数据',
        content: '将导出供应商、API Key、成员、群聊、单聊、派活存档与自定义角色为一个备份文件。文件含明文 Key，只自己保管，不要发给别人。',
        confirmLabel: '导出');
    if (ok != true || !mounted) return;
    final done = await widget.controller.exportBackup();
    if (!done && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('导出失败，请重试')));
    }
  }

  Future<void> _importBackup() async {
    final c = widget.controller;
    Map<String, dynamic>? backup;
    try {
      backup = await c.pickBackupFile();
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('选择文件失败，请重试')));
      }
      return;
    }
    if (backup == null || !mounted) return;
    final ok = await showIosConfirm(context,
        title: '导入备份并覆盖',
        content: c.backupSummary(backup),
        confirmLabel: '覆盖导入');
    if (ok != true || !mounted) return;
    await c.applyBackup(backup);
    if (mounted) {
      setState(() { _expandedProviderId = null; _draftPreset = null; });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已导入备份，供应商、Key、成员与记录已恢复')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // 设置页圆角四档：分组外卡 24 / 内面板 18 / 控件 14 / 小图标块 10。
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
              color: color, borderRadius: BorderRadius.circular(10)),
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
                      leading: iconTile(Icons.save_alt_rounded, const Color(0xFF34C759)),
                      title: '导出全部数据（备份）',
                      subtitle: '供应商 · Key · 成员 · 聊天 · 派活',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: _exportBackup,
                    ),
                    hairline(),
                    navRow(
                      leading: iconTile(Icons.upload_file_rounded, const Color(0xFFFF9500)),
                      title: '导入备份恢复',
                      subtitle: '选 hanlin-backup 文件 · 覆盖当前数据',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: _importBackup,
                    ),
                    hairline(),
                    navRow(
                      leading: iconTile(Icons.ios_share_rounded, const Color(0xFF007AFF)),
                      title: '导出聊天记录',
                      subtitle: '全部群聊与单聊 · Markdown',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: () async {
                        final ok = await c.exportAllChats();
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('导出失败，请重试')));
                        }
                      },
                    ),
                    hairline(),
                    navRow(
                      leading: iconTile(Icons.delete_sweep_outlined, const Color(0xFFFF3B30)),
                      title: '清空记录',
                      subtitle: '保留 Key、成员与派活存档',
                      titleColor: const Color(0xFFFF3B30),
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: _confirmClearAll,
                    ),
                  ]),
                  sectionTitle('外观'),
                  // 分段控件本身即一层灰轨道+白滑块，不再套白卡（去套娃）。
                  IosSegmented<ThemeMode>(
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
                          subtitle: c.getEntityStatus(m.id).label.isEmpty ? '${c.providerLabelOf(m)} · ${m.model}' : '${c.providerLabelOf(m)} · ${m.model} · ${c.getEntityStatus(m.id).label}',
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
                      leading: iconTile(Icons.person_add_alt_1_outlined, const Color(0xFF34C759)),
                      title: '添加成员',
                      subtitle: '可选任意供应商 / 自定义接口',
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
                      if (_expandedProviderId ==
                          c.providers.values.elementAt(i).id)
                        _ProviderEditorInline(
                          key: ValueKey(
                              'prov-${c.providers.values.elementAt(i).id}'),
                          controller: c,
                          existing: c.providers.values.elementAt(i),
                          onDeleted: () =>
                              setState(() => _expandedProviderId = null),
                        ),
                    ],
                    if (_draftPreset != null) ...[
                      hairline(indent: 66),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Row(children: [
                          const Expanded(
                            child: Text('添加供应商',
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                            tooltip: '取消添加',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 19),
                            onPressed: () => setState(() {
                              _draftPreset = null;
                              _expandedProviderId = null;
                            }),
                          ),
                        ]),
                      ),
                      _ProviderEditorInline(
                        key: ValueKey('draft-${_draftPreset!.$1}'),
                        controller: c,
                        draftName: _draftPreset!.$1,
                        draftBaseUrl: _draftPreset!.$2,
                        draftModel: _draftPreset!.$3,
                        onCreated: (pid) => setState(() {
                          _draftPreset = null;
                          _expandedProviderId = pid;
                        }),
                        onDeleted: () => setState(() {
                          _draftPreset = null;
                          _expandedProviderId = null;
                        }),
                      ),
                    ],
                    hairline(indent: 66),
                    navRow(
                      leading: iconTile(
                          Icons.add_circle_outline_rounded, const Color(0xFF34C759)),
                      title: '添加供应商',
                      subtitle: '选常用供应商只填 Key，也可完全自定义',
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: scheme.outline),
                      onTap: _openProviderEditor,
                    ),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Text(
                      'AMD 与 OpenRouter 只是预置，任意 OpenAI 兼容接口都可添加为供应商，成员编辑时选用；所有供应商都可删除（卡片标题行红色图标），删后可从预置重新添加。删 Key 只清密钥、保留供应商。',
                      style: TextStyle(
                          fontSize: 12, height: 1.5, color: scheme.onSurfaceVariant),
                    ),
                  ),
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
                            '自定义供应商：接口需 OpenAI 兼容（/chat/completions、/models），如 dl.new 填 https://api.dl.new/v1。\n'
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
                    child: Text('翰林院 · v1.9.4',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant)),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text('设计语言统一 · 多群聊 · 派活多单并行 · 固定签名可覆盖安装',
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
    final scheme = Theme.of(context).colorScheme;
    final st = c.getProviderStatus(p.id);
    final related = [
      if (c.host.providerId == p.id) c.host,
      ...c.members.where((m) => m.providerId == p.id),
    ];
    final expanded = _expandedProviderId == p.id;
    return InkWell(
      onTap: () => setState(
          () => _expandedProviderId = expanded ? null : p.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: p.badgeColor, borderRadius: BorderRadius.circular(10)),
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
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: st.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Text(p.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 2),
                Text(
                  related.isEmpty
                      ? (p.modelPresets.isNotEmpty
                          ? (st.label.isEmpty
                              ? p.modelPresets.first
                              : '${st.label} · ${p.modelPresets.first}')
                          : st.label)
                      : (st.label.isEmpty
                          ? related.first.model
                          : '${st.label} · ${related.first.model}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '删除供应商',
            icon: const Icon(Icons.delete_outline_rounded,
                color: Color(0xFFFF3B30)),
            onPressed: () => _confirmDeleteProvider(p),
          ),
          Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: scheme.outline),
        ]),
      ),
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
              color: const Color(0xFFFF3B30),
              onPressed: onDelete,
            ),
          SmallSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Key 输入：普通明文输入框，正常键盘，可调剪切板粘贴。
/// 全软件禁用安全键盘：不用 obscureText/密码键盘类型，不遮掩。
class _PlainKeyField extends StatelessWidget {
  final TextEditingController controller;
  final InputDecoration decoration;
  final VoidCallback? onClear;
  const _PlainKeyField(
      {required this.controller, required this.decoration, this.onClear});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
      controller: controller,
      keyboardType: TextInputType.text,
      obscureText: false,
      autocorrect: false,
      enableSuggestions: true,
      enableInteractiveSelection: true,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      contextMenuBuilder: (context, editableTextState) =>
          AdaptiveTextSelectionToolbar.editableText(
              editableTextState: editableTextState),
      decoration: decoration.copyWith(
        suffixIcon: onClear != null && value.text.isNotEmpty
            ? IconButton(
                tooltip: '删除 Key',
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: Color(0xFFFF3B30)),
                onPressed: onClear,
              )
            : null,
      ),
      ),
    );
  }
}

/// 供应商编辑：设置页折叠卡内展开，紧凑版。
/// 名称/接口地址/Key（正常键盘）/默认模型、拉模型、
/// 测试、保存；删 Key 在 Key 框内，删供应商只用标题行垃圾桶。
class _ProviderEditorInline extends StatefulWidget {
  final AppController controller;
  final ProviderConfig? existing;
  final String draftName;
  final String draftBaseUrl;
  final String draftModel;
  final ValueChanged<String>? onCreated;
  final VoidCallback? onDeleted;
  const _ProviderEditorInline({
    super.key,
    required this.controller,
    this.existing,
    this.draftName = '',
    this.draftBaseUrl = '',
    this.draftModel = '',
    this.onCreated,
    this.onDeleted,
  });

  @override
  State<_ProviderEditorInline> createState() => _ProviderEditorInlineState();
}

class _ProviderEditorInlineState extends State<_ProviderEditorInline> {
  ProviderConfig? _provider;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _baseCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _modelCtrl;
  bool _testing = false;
  bool _fetching = false;
  List<String> _modelOptions = [];
  String? _result;
  bool _resultOk = false;

  @override
  void initState() {
    super.initState();
    _provider = widget.existing;
    final p = _provider;
    _nameCtrl = TextEditingController(text: p?.name ?? widget.draftName);
    _baseCtrl = TextEditingController(text: p?.baseUrl ?? widget.draftBaseUrl);
    _keyCtrl = TextEditingController(text: p?.apiKey ?? '');
    _modelCtrl = TextEditingController(
        text: p != null && p.modelPresets.isNotEmpty
            ? p.modelPresets.first
            : widget.draftModel);
    if (p != null) _modelOptions = widget.controller.getModelOptions(p.id);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _baseCtrl.dispose();
    _keyCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  void _show(String msg, bool ok) {
    if (!mounted) return;
    setState(() {
      _result = msg;
      _resultOk = ok;
    });
  }

  String? _validate({bool needKey = true}) {
    if (_nameCtrl.text.trim().isEmpty) return '请填写供应商名称';
    if (!_baseCtrl.text.trim().startsWith('http')) {
      return '请填写接口地址（OpenAI 兼容，如 https://api.dl.new/v1）';
    }
    if (needKey && _keyCtrl.text.trim().isEmpty) return '请填写 API Key';
    if (_modelCtrl.text.trim().isEmpty) return '请填写默认模型 ID';
    return null;
  }

  /// 保存当前填写。草稿首次保存即创建供应商并留在本页（变编辑态）。
  bool _save() {
    final err = _validate();
    if (err != null) {
      _show(err, false);
      return false;
    }
    final c = widget.controller;
    final p = _provider;
    if (p == null) {
      final dup = c.providers.values.any((e) =>
          e.name == _nameCtrl.text.trim() &&
          e.baseUrl.replaceAll(RegExp(r'/+$'), '') ==
              _baseCtrl.text.trim().replaceAll(RegExp(r'/+$'), ''));
      if (dup) {
        _show('已有同名同地址的供应商，不用重复添加', false);
        return false;
      }
      final pid = c.addProvider(
        name: _nameCtrl.text,
        baseUrl: _baseCtrl.text,
        apiKey: _keyCtrl.text,
        model: _modelCtrl.text,
      );
      setState(() => _provider = c.providers[pid]);
      widget.onCreated?.call(pid);
    } else {
      c.saveProvider(p.id,
          newKey: _keyCtrl.text,
          newBaseUrl: _baseCtrl.text,
          newName: _nameCtrl.text,
          newModel: _modelCtrl.text);
    }
    return true;
  }

  /// 一个按钮：先测试连接验 Key，成功再拉取模型列表。
  Future<void> _testAndFetch() async {
    final err = _validate();
    if (err != null) {
      _show(err, false);
      return;
    }
    setState(() {
      _testing = true;
      _result = null;
    });
    final c = widget.controller;
    String? testErr;
    if (_provider == null) {
      testErr = await c.testProviderDraft(
        baseUrl: _baseCtrl.text,
        apiKey: _keyCtrl.text,
        model: _modelCtrl.text,
      );
    } else {
      if (!_save()) {
        setState(() => _testing = false);
        return;
      }
      testErr = await c.testProvider(_provider!.id);
    }
    if (!mounted) return;
    if (testErr != null) {
      setState(() => _testing = false);
      _show('测试失败：$testErr', false);
      return;
    }
    setState(() => _fetching = true);
    List<String> options;
    String? fetchErr;
    if (_provider == null) {
      final (list, e) = await c.fetchModelsDraft(
          baseUrl: _baseCtrl.text, apiKey: _keyCtrl.text);
      options = list;
      fetchErr = e;
    } else {
      fetchErr = await c.refreshProviderModels(_provider!.id);
      options = c.getModelOptions(_provider!.id);
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _fetching = false;
      if (fetchErr == null) _modelOptions = options;
    });
    _show(
        fetchErr == null
            ? '连接成功，已拉取 ${_modelOptions.length} 个模型，点默认模型框滑动选择${_baseCtrl.text.contains('api.dl.new') && _modelOptions.length == 1 ? '（dl.new 免费档只有这 1 个 DeepSeek 模型，GLM/Hy4/Kimi 是付费档）' : ''}'
            : '连接成功，但拉取模型失败：$fetchErr',
        fetchErr == null);
  }

  void _deleteKey() {
    final p = _provider;
    if (p != null) widget.controller.deleteProviderKey(p.id);
    setState(() => _keyCtrl.clear());
    _show('已删除 Key，供应商保留', true);
  }

  Widget _caption(String text) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 6),
        child: Text(text,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  @override
  Widget build(BuildContext context) {
    final p = _provider;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dense = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: dark ? const Color(0xFF3A3A3C) : Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide:
            BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.2),
      ),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF7F7FA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: dark ? 0.35 : 0.55),
            width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _caption('名称'),
          TextField(
            controller: _nameCtrl,
            decoration: dense.copyWith(hintText: '如 dl.new / Kimi'),
          ),
          const SizedBox(height: 10),
          _caption('接口地址'),
          TextField(
            controller: _baseCtrl,
            keyboardType: TextInputType.text,
            decoration: dense.copyWith(hintText: 'https://api.dl.new/v1'),
          ),
          const SizedBox(height: 10),
          _caption('API Key'),
          _PlainKeyField(
            controller: _keyCtrl,
            onClear: _deleteKey,
            decoration: dense.copyWith(hintText: '仅存本机'),
          ),
          const SizedBox(height: 10),
          _caption('默认模型'),
          DropdownMenu<String>(
            controller: _modelCtrl,
            trailingIcon: const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
            selectedTrailingIcon:
                const Icon(Icons.keyboard_arrow_up_rounded, size: 22),
            expandedInsets: EdgeInsets.zero,
            menuHeight: 280,
            enableFilter: true,
            requestFocusOnTap: true,
            hintText: '如 deepseek-chat',
            inputDecorationTheme: InputDecorationTheme(
              isDense: true,
              filled: true,
              fillColor: dark ? const Color(0xFF3A3A3C) : Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary, width: 1.2),
              ),
            ),
            dropdownMenuEntries: [
              for (final m in <String>{
                if (_modelCtrl.text.trim().isNotEmpty) _modelCtrl.text.trim(),
                ..._modelOptions,
              })
                DropdownMenuEntry<String>(value: m, label: m),
            ],
            onSelected: (v) {
              if (v != null) setState(() => _modelCtrl.text = v);
            },
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () {
                    if (_save()) _show('已保存', true);
                  },
                  child: const Text('保存'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  onPressed: (_testing || _fetching) ? null : _testAndFetch,
                  icon: (_testing || _fetching)
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded, size: 17),
                  label: Text(_testing
                      ? '测试中…'
                      : (_fetching ? '拉取中…' : '测试连接并拉取模型')),
                ),
              ),
            ),
          ]),
          if (_result != null) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onLongPress: () async {
                await Clipboard.setData(ClipboardData(text: _result!));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('已复制')));
                }
              },
              child: Text(_result!,
                  style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: _resultOk
                          ? const Color(0xFF34C759)
                          : const Color(0xFFFF3B30))),
            ),
          ],
          const SizedBox(height: 10),
          if (p != null && p.keyLink.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => launchUrl(Uri.parse(p.keyLink),
                    mode: LaunchMode.externalApplication),
                child: const Text('拿 Key ↗', style: TextStyle(fontSize: 12.5)),
              ),
            ),
        ],
      ),
    );
  }
}
