import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'services/api_service.dart';
import 'services/storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService storage = StorageService();

  ThemeMode themeMode = ThemeMode.system;
  bool hostSummaryEnabled = true;

  late Map<String, ProviderConfig> providers;
  Set<String> deletedBuiltinProviders = {}; // 用户删除的内置供应商，重启不复活，可从预置重新添加
  late MemberConfig host;
  late List<MemberConfig> members;

  List<GroupChat> groups = [];
  String activeGroupId = '';
  GroupChat get activeGroup =>
      groups.firstWhere((g) => g.id == activeGroupId, orElse: () => groups.first);
  /// 兼容旧调用：当前群聊的消息列表。
  List<ChatMessage> get groupMsgs => activeGroup.msgs;
  set groupMsgs(List<ChatMessage> v) => activeGroup.msgs = v;
  Map<String, List<ChatMessage>> dmMsgs = {};
  List<TaskArchive> tasks = [];

  String statsDate = AppHelpers.todayKey();
  Map<String, MemberStat> statsByMember = {};
  Map<String, String> statusMap = {}; // id -> 'green' | 'red'
  Map<String, List<String>> fetchedModels = {};

  // Office dispatch draft
  String dispatchTitle = '';
  String dispatchContent = '';
  Map<String, bool> dispatchSelected = {};
  Map<String, String> dispatchRoles = {};
  List<ChatAttachment> dispatchAttachments = [];

  void addDispatchAttachments(List<ChatAttachment> items) {
    dispatchAttachments = [...dispatchAttachments, ...items].take(6).toList();
    notifyListeners();
  }

  void removeDispatchAttachment(int index) {
    if (index < 0 || index >= dispatchAttachments.length) return;
    dispatchAttachments = [...dispatchAttachments]..removeAt(index);
    notifyListeners();
  }
  List<RolePreset> customRoles = [];
  List<RolePreset> get allRoles => [...kRolePresets, ...customRoles];
  RolePreset? roleByName(String name) {
    for (final r in allRoles) { if (r.name == name) return r; }
    return null;
  }

  bool initialized = false;

  Future<void> init() async {
    await storage.init();
    _initDefaults();
    _loadSaved();
    _ensureTodayStats();
    for (var i = 0; i < members.length; i++) {
      final m = members[i];
      dispatchSelected[m.id] = m.enabled;
      dispatchRoles[m.id] = kRolePresets[i % kRolePresets.length].name;
    }
    initialized = true;
    notifyListeners();
    unawaited(_requestNotificationPermission());
  }

  void _initDefaults() {
    providers = {
      'amd': ProviderConfig(
        id: 'amd',
        name: 'AMD Token Factory',
        shortName: 'AMD',
        badgeColorValue: 0xFFEF4444,
        defaultBaseUrl: 'https://developer.amd.com.cn/radeon/api/v1',
        baseUrl: 'https://developer.amd.com.cn/radeon/api/v1',
        keyPlaceholder: '粘贴以 rc- 开头的 Key',
        keyLink: 'https://developer.amd.com.cn',
        apiKey: '',
        modelPresets: const [
          'GLM-5.3-Flash',
          'DeepSeek-V4.1-Flash',
          'Qwen3.8-27B',
        ],
      ),
      'openrouter': ProviderConfig(
        id: 'openrouter',
        name: 'OpenRouter',
        shortName: 'OR',
        badgeColorValue: 0xFF10B981,
        defaultBaseUrl: 'https://openrouter.ai/api/v1',
        baseUrl: 'https://openrouter.ai/api/v1',
        keyPlaceholder: '粘贴以 sk-or- 开头的 Key',
        keyLink: 'https://openrouter.ai/keys',
        apiKey: '',
        modelPresets: const [
          'openrouter/free',
          'z-ai/glm-5.3:free',
          'nvidia/nemotron-3-ultra-550b-a55b:free',
          'google/gemma-4-31b-it:free',
          'nvidia/nemotron-3.5-lightning:free',
        ],
      ),
    };

    host = MemberConfig(
      id: 'host',
      name: '奈雪',
      shortText: '奈',
      colorValue: 0xFFD97706,
      providerId: 'amd',
      model: 'Qwen3.8-27B',
      enabled: true,
      isHost: true,
    );

    members = [
      MemberConfig(
        id: 'glm',
        name: 'GLM',
        shortText: 'G',
        colorValue: 0xFF3B82F6,
        providerId: 'amd',
        model: 'GLM-5.3-Flash',
      ),
      MemberConfig(
        id: 'deepseek',
        name: 'DeepSeek',
        shortText: 'DS',
        colorValue: 0xFF6366F1,
        providerId: 'amd',
        model: 'DeepSeek-V4.1-Flash',
      ),
      MemberConfig(
        id: 'amd',
        name: 'AMD',
        shortText: 'Q',
        colorValue: 0xFFEF4444,
        providerId: 'amd',
        model: 'Qwen3.8-27B',
      ),
      MemberConfig(
        id: 'openrouter',
        name: 'OpenRouter',
        shortText: 'OR',
        colorValue: 0xFF10B981,
        providerId: 'openrouter',
        model: 'openrouter/free',
      ),
    ];
  }

  void _loadSaved() {
    final cfg = storage.getJsonMap(StorageService.kConfig);
    if (cfg != null) {
      final tm = cfg['theme'] as String?;
      if (tm == 'light') {
        themeMode = ThemeMode.light;
      } else if (tm == 'dark') {
        themeMode = ThemeMode.dark;
      } else {
        themeMode = ThemeMode.system;
      }
      hostSummaryEnabled = cfg['hostSummaryEnabled'] != false;

      if (cfg['providers'] is Map) {
        final pm = Map<String, dynamic>.from(cfg['providers'] as Map);
        for (final entry in providers.entries) {
          if (pm[entry.key] is Map) {
            final saved = Map<String, dynamic>.from(pm[entry.key] as Map);
            entry.value.apiKey = saved['apiKey'] as String? ?? '';
            final b = saved['baseUrl'] as String? ?? '';
            entry.value.baseUrl = b.isNotEmpty ? b : entry.value.defaultBaseUrl;
          }
        }
        // 用户添加的自定义供应商全量恢复
        for (final e in pm.entries) {
          if (providers.containsKey(e.key) || e.value is! Map) continue;
          final saved = Map<String, dynamic>.from(e.value as Map);
          if (saved['isCustom'] != true) continue;
          final p = ProviderConfig.fromJson(saved);
          if (p.id.isNotEmpty && p.baseUrl.isNotEmpty) providers[p.id] = p;
        }
      }

      if (cfg['deletedProviders'] is List) {
        deletedBuiltinProviders = (cfg['deletedProviders'] as List)
            .map((e) => e.toString())
            .where((e) => e == 'amd' || e == 'openrouter')
            .toSet();
        for (final id in deletedBuiltinProviders) {
          providers.remove(id);
        }
      }

      if (cfg['host'] is Map) {
        final hm = Map<String, dynamic>.from(cfg['host'] as Map);
        host.model = hm['model'] as String? ?? host.model;
        host.independentKey = hm['independentKey'] as String? ?? '';
        final hp = hm['providerId'] as String? ?? '';
        host.providerId = (hp == 'custom' || providers.containsKey(hp))
            ? hp
            : (providers.isNotEmpty ? providers.keys.first : 'custom');
        host.customBaseUrl = hm['customBaseUrl'] as String? ?? '';
        final hn = hm['name'] as String? ?? '';
        if (hn.isNotEmpty) {
          host.name = hn;
          host.shortText = hn.substring(0, 1);
        }
        host.colorValue = (hm['colorValue'] as num?)?.toInt() ?? host.colorValue;
      }

      if (cfg['members'] is List) {
        final list = (cfg['members'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        const staleOpenRouter = {
          'deepseek/deepseek-chat-v3-0324:free',
          'qwen/qwen3-235b-a22b:free',
          'meta-llama/llama-3.3-70b-instruct:free',
        };
        if (list.any((m) => m.containsKey('name'))) {
          // v1.3 全量格式：以保存列表为准（删除的内置成员不复活）
          members = list
              .map(MemberConfig.fromJson)
              .where((m) => m.id.isNotEmpty && m.id != 'host')
              .toList();
          for (final m in members) {
            if (m.providerId == 'openrouter' &&
                staleOpenRouter.contains(m.model)) {
              m.model = 'openrouter/free';
            }
          }
        } else {
          // 旧版增量格式：合并进内置成员
          for (final map in list) {
            final idx = members.indexWhere((m) => m.id == map['id']);
            if (idx < 0) continue;
            members[idx].model = map['model'] as String? ?? members[idx].model;
            if (members[idx].providerId == 'openrouter' &&
                staleOpenRouter.contains(members[idx].model)) {
              members[idx].model = 'openrouter/free';
            }
            members[idx].enabled = map['enabled'] != false;
            members[idx].independentKey =
                map['independentKey'] as String? ?? '';
          }
        }
      }
    }

    // dl.new 不支持 deepseek-chat，旧预置保存的默认模型迁移到其实际模型
    for (final p in providers.values) {
      if (p.baseUrl.contains('api.dl.new')) {
        p.modelPresets = [
          for (final m in p.modelPresets)
            m == 'deepseek-chat' ? 'deepseek/deepseek-v4.1-flash-1214' : m
        ];
      }
    }
    for (final m in members) {
      final p = providers[m.providerId];
      if (p != null &&
          p.baseUrl.contains('api.dl.new') &&
          m.model == 'deepseek-chat') {
        m.model = 'deepseek/deepseek-v4.1-flash-1214';
      }
    }

    // 成员指向已删除的供应商时切到现有供应商，避免悬空
    for (final m in members) {
      if (m.providerId != 'custom' && !providers.containsKey(m.providerId)) {
        m.providerId = providers.isNotEmpty ? providers.keys.first : 'custom';
        if (m.providerId == 'custom') m.customBaseUrl = '';
      }
    }
    if (host.providerId != 'custom' &&
        !providers.containsKey(host.providerId)) {
      host.providerId = providers.isNotEmpty ? providers.keys.first : 'custom';
      if (host.providerId == 'custom') host.customBaseUrl = '';
    }

    final groupsList = storage.getJsonList(StorageService.kGroups);
    if (groupsList != null && groupsList.isNotEmpty) {
      groups = groupsList.whereType<Map>()
          .map((e) => GroupChat.fromJson(Map<String, dynamic>.from(e)))
          .where((g) => g.id.isNotEmpty).toList();
    }
    if (groups.isEmpty) {
      // 迁移旧版单群聊记录为默认群
      final gList = storage.getJsonList(StorageService.kGroupMsgs);
      final legacy = gList == null ? <ChatMessage>[] : gList.whereType<Map>()
          .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e))).toList();
      groups = [GroupChat(id: 'group_default', name: '群聊', msgs: legacy,
          createdAt: DateTime.now().millisecondsSinceEpoch)];
      _persistGroups();
    }
    final savedActive = storage.getJsonMap(StorageService.kActiveGroup)?['id'] as String?;
    activeGroupId = groups.any((g) => g.id == savedActive) ? savedActive! : groups.first.id;

    final dMap = storage.getJsonMap(StorageService.kDmMsgs);
    if (dMap != null) {
      dmMsgs = dMap.map((k, v) {
        final list = (v is List ? v : [])
            .whereType<Map>()
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        return MapEntry(k, list);
      });
    }

    final tList = storage.getJsonList(StorageService.kTasks);
    if (tList != null) {
      tasks = tList
          .whereType<Map>()
          .map((e) => TaskArchive.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    // 上次运行被杀时留下的 pending/running 不能永久转圈或占派活名额
    var recovered = false;
    void recoverMsgs(List<ChatMessage> list) {
      for (final m in list) {
        if (m.state == MsgState.pending) {
          m.state = MsgState.error;
          m.error = '上次运行中断，未收到回复，可点重试';
          recovered = true;
        }
      }
    }
    for (final g in groups) { recoverMsgs(g.msgs); }
    for (final list in dmMsgs.values) { recoverMsgs(list); }
    for (final t in tasks) {
      if (t.running) {
        t.running = false;
        recovered = true;
        for (final r in t.results) {
          if (r.state == MsgState.pending) {
            r.state = MsgState.error;
            r.error = '上次运行中断，未完成';
          }
        }
        final hs = t.hostSummary;
        if (hs != null && hs.state == MsgState.pending) {
          hs.state = MsgState.error;
          hs.error = '上次运行中断，汇总未生成';
        }
      }
    }
    if (recovered) {
      _persistGroups();
      _persistDm();
      _persistTasks();
    }

    final sMap = storage.getJsonMap(StorageService.kStats);
    if (sMap != null) {
      statsDate = sMap['date'] as String? ?? AppHelpers.todayKey();
      if (sMap['byMember'] is Map) {
        final bm = Map<String, dynamic>.from(sMap['byMember'] as Map);
        statsByMember = bm.map((k, v) => MapEntry(
            k, MemberStat.fromJson(Map<String, dynamic>.from(v as Map))));
      }
    }

    final stMap = storage.getJsonMap(StorageService.kStatus);
    if (stMap != null) {
      statusMap = stMap.map((k, v) => MapEntry(k, v.toString()));
    }

    final crList = storage.getJsonList(StorageService.kCustomRoles);
    if (crList != null) {
      customRoles = crList.whereType<Map>()
          .map((e) => RolePreset.fromJson(Map<String, dynamic>.from(e)))
          .where((r) => r.name.isNotEmpty).toList();
    }
    final fm = storage.getJsonMap(StorageService.kFetchedModels);
    if (fm != null) {
      fetchedModels = fm.map((k, v) => MapEntry(
          k, (v is List ? v : const []).map((e) => e.toString()).toList()));
    }
  }

  void _ensureTodayStats() {
    final tk = AppHelpers.todayKey();
    if (statsDate != tk) {
      statsDate = tk;
      statsByMember = {};
      _persistStats();
    }
  }

  Future<void> _persistConfig() => storage.setJson(StorageService.kConfig, {
        'theme': themeMode == ThemeMode.light
            ? 'light'
            : (themeMode == ThemeMode.dark ? 'dark' : 'system'),
        'hostSummaryEnabled': hostSummaryEnabled,
        'host': host.toJson(),
        'providers': providers.map((k, v) => MapEntry(k, v.toJson())),
        'deletedProviders': deletedBuiltinProviders.toList(),
        'members': members.map((e) => e.toJson()).toList(),
      });

  Future<void> _persistGroups() => storage.setJson(
      StorageService.kGroups, groups.map((e) => e.toJson()).toList());
  Future<void> _persistGroup() => _persistGroups();

  Future<void> _persistDm() => storage.setJson(
        StorageService.kDmMsgs,
        dmMsgs.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
      );

  Future<void> _persistTasks() => storage.setJson(
      StorageService.kTasks, tasks.map((e) => e.toJson()).toList());

  Future<void> _persistStats() => storage.setJson(StorageService.kStats, {
        'date': statsDate,
        'byMember': statsByMember.map((k, v) => MapEntry(k, v.toJson())),
      });

  Future<void> _persistStatus() =>
      storage.setJson(StorageService.kStatus, statusMap);

  List<MemberConfig> get enabledMembers =>
      members.where((m) => m.enabled).toList();

  MemberConfig? getEntity(String id) {
    if (id == 'host') return host;
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  String getEffectiveKey(MemberConfig m) {
    if (m.independentKey.trim().isNotEmpty) return m.independentKey.trim();
    return providers[m.providerId]?.apiKey.trim() ?? '';
  }

  String getMemberBaseUrl(MemberConfig m) {
    if (m.providerId == 'custom') return m.customBaseUrl.trim();
    return getEffectiveBaseUrl(m.providerId);
  }

  String getEffectiveBaseUrl(String providerId) {
    final p = providers[providerId];
    if (p == null) return '';
    return p.baseUrl.trim().isNotEmpty ? p.baseUrl.trim() : p.defaultBaseUrl;
  }

  MemberStatus getEntityStatus(String id) {
    final e = getEntity(id);
    if (e == null) return MemberStatus.gray;
    if (getEffectiveKey(e).isEmpty) return MemberStatus.gray;
    final rec = statusMap[id];
    if (rec == 'green') return MemberStatus.green;
    if (rec == 'red') return MemberStatus.red;
    return MemberStatus.yellow;
  }

  MemberStatus getProviderStatus(String pid) {
    final p = providers[pid];
    if (p == null || p.apiKey.trim().isEmpty) return MemberStatus.gray;
    final related = <String?>[];
    if (host.providerId == pid && host.independentKey.isEmpty) {
      related.add(statusMap['host']);
    }
    for (final m in members) {
      if (m.providerId == pid && m.independentKey.isEmpty) {
        related.add(statusMap[m.id]);
      }
    }
    if (related.contains('green')) return MemberStatus.green;
    if (related.contains('red')) return MemberStatus.red;
    return MemberStatus.yellow;
  }

  void _setEntityStatus(String id, String st) {
    statusMap[id] = st;
    _persistStatus();
  }

  void _invalidateProviderStatus(String pid) {
    if (host.providerId == pid && host.independentKey.isEmpty) {
      statusMap.remove('host');
    }
    for (final m in members) {
      if (m.providerId == pid && m.independentKey.isEmpty) {
        statusMap.remove(m.id);
      }
    }
    _persistStatus();
  }

  void _recordStat(String id) {
    _ensureTodayStats();
    final cur = statsByMember[id] ?? MemberStat();
    cur.count += 1;
    cur.lastAt = DateTime.now().millisecondsSinceEpoch;
    statsByMember[id] = cur;
    _persistStats();
  }

  MemberStat getStat(String id) {
    _ensureTodayStats();
    return statsByMember[id] ?? MemberStat();
  }

  // Settings mutations
  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _persistConfig();
    notifyListeners();
  }

  void setHostSummaryEnabled(bool val) {
    hostSummaryEnabled = val;
    _persistConfig();
    notifyListeners();
  }

  void setMemberEnabled(String id, bool val) {
    final m = getEntity(id);
    if (m == null || m.isHost) return;
    m.enabled = val;
    dispatchSelected[id] = val;
    _persistConfig();
    notifyListeners();
  }

  void setMemberModel(String id, String modelId) {
    final m = getEntity(id);
    if (m == null) return;
    m.model = modelId.trim();
    statusMap.remove(id);
    _persistStatus();
    _persistConfig();
    notifyListeners();
  }

  /// 新增自定义成员，返回新成员 id。
  String addMember({
    required String name,
    required String providerId,
    required String model,
    String customBaseUrl = '',
    String independentKey = '',
    int colorValue = 0xFF0EA5E9,
  }) {
    final trimmed = name.trim();
    final m = MemberConfig(
      id: AppHelpers.genId('member'),
      name: trimmed,
      shortText: trimmed.isEmpty
          ? '?'
          : trimmed.substring(0, trimmed.length >= 2 && RegExp(r'^[A-Za-z]').hasMatch(trimmed) ? 2 : 1),
      colorValue: colorValue,
      providerId: providerId,
      model: model.trim(),
      independentKey: independentKey.trim(),
      isBuiltin: false,
      customBaseUrl: customBaseUrl.trim(),
    );
    members.add(m);
    dispatchSelected[m.id] = true;
    dispatchRoles[m.id] = kRolePresets[members.length % kRolePresets.length].name;
    _persistConfig();
    notifyListeners();
    return m.id;
  }

  void updateMember(
    String id, {
    String? name,
    String? providerId,
    String? model,
    String? customBaseUrl,
    String? independentKey,
    int? colorValue,
  }) {
    final m = getEntity(id);
    if (m == null) return;
    if (name != null && name.trim().isNotEmpty) {
      m.name = name.trim();
      m.shortText = m.name.substring(
          0, m.name.length >= 2 && RegExp(r'^[A-Za-z]').hasMatch(m.name) ? 2 : 1);
    }
    if (providerId != null) m.providerId = providerId;
    if (model != null && model.trim().isNotEmpty) m.model = model.trim();
    if (customBaseUrl != null) m.customBaseUrl = customBaseUrl.trim();
    if (independentKey != null) m.independentKey = independentKey.trim();
    if (colorValue != null) m.colorValue = colorValue;
    statusMap.remove(id);
    _persistStatus();
    _persistConfig();
    notifyListeners();
  }

  /// 删除成员（主持不可删）。同步清理单聊、派活选择与状态。
  bool deleteMember(String id) {
    final m = getEntity(id);
    if (m == null || m.isHost) return false;
    members.removeWhere((e) => e.id == id);
    for (final g in groups) { g.memberIds.remove(id); }
    _persistGroups();
    dmMsgs.remove(id);
    dispatchSelected.remove(id);
    dispatchRoles.remove(id);
    statusMap.remove(id);
    _persistDm();
    _persistStatus();
    _persistConfig();
    notifyListeners();
    return true;
  }

  /// 成员行显示的供应商名：自定义供应商显示其名称，内置保持原标签。
  String providerLabelOf(MemberConfig m) {
    final p = providers[m.providerId];
    if (p != null && p.isCustom) return p.name;
    return m.providerLabel;
  }

  /// 添加自定义供应商（OpenAI 兼容接口），返回新供应商 id。
  String addProvider({
    required String name,
    required String baseUrl,
    required String apiKey,
    required String model,
  }) {
    final trimmed = name.trim();
    // 从预置重新添加已删除的内置供应商时，恢复其内置身份（徽标/拿Key链接/模型预置）
    final builtinId = (trimmed == 'AMD' || trimmed == 'AMD Token Factory') &&
            baseUrl.contains('amd.com.cn')
        ? 'amd'
        : (trimmed == 'OpenRouter' && baseUrl.contains('openrouter.ai')
            ? 'openrouter'
            : null);
    if (builtinId != null && !providers.containsKey(builtinId)) {
      final isAmd = builtinId == 'amd';
      providers[builtinId] = ProviderConfig(
        id: builtinId,
        name: isAmd ? 'AMD Token Factory' : 'OpenRouter',
        shortName: isAmd ? 'AMD' : 'OR',
        badgeColorValue: isAmd ? 0xFFEF4444 : 0xFF10B981,
        defaultBaseUrl: isAmd
            ? 'https://developer.amd.com.cn/radeon/api/v1'
            : 'https://openrouter.ai/api/v1',
        baseUrl: baseUrl.trim(),
        keyPlaceholder: isAmd ? '粘贴以 rc- 开头的 Key' : '粘贴以 sk-or- 开头的 Key',
        keyLink:
            isAmd ? 'https://developer.amd.com.cn' : 'https://openrouter.ai/keys',
        apiKey: apiKey.trim(),
        modelPresets: [
          model.trim(),
          ...(isAmd
              ? const ['GLM-5.3-Flash', 'DeepSeek-V4.1-Flash', 'Qwen3.8-27B']
              : const [
                  'openrouter/free',
                  'z-ai/glm-5.3:free',
                  'nvidia/nemotron-3-ultra-550b-a55b:free',
                  'google/gemma-4-31b-it:free',
                  'nvidia/nemotron-3.5-lightning:free',
                ]),
        ].where((e) => e.isNotEmpty).toSet().toList(),
      );
      deletedBuiltinProviders.remove(builtinId);
      _persistConfig();
      notifyListeners();
      return builtinId;
    }
    const palette = [
      0xFF0EA5E9, 0xFF8B5CF6, 0xFFEC4899, 0xFFF97316,
      0xFF14B8A6, 0xFF6366F1, 0xFFD97706, 0xFF64748B,
    ];
    final customCount = providers.values.where((p) => p.isCustom).length;
    final p = ProviderConfig(
      id: AppHelpers.genId('provider'),
      name: trimmed,
      shortName: trimmed.isEmpty
          ? '?'
          : trimmed.substring(
              0,
              trimmed.length >= 2 && RegExp(r'^[A-Za-z]').hasMatch(trimmed)
                  ? 2
                  : 1),
      badgeColorValue: palette[customCount % palette.length],
      defaultBaseUrl: baseUrl.trim(),
      baseUrl: baseUrl.trim(),
      keyPlaceholder: '粘贴 API Key',
      keyLink: '',
      apiKey: apiKey.trim(),
      modelPresets: [model.trim()],
      isCustom: true,
    );
    providers[p.id] = p;
    _persistConfig();
    notifyListeners();
    return p.id;
  }

  /// 删除整个供应商（含内置 AMD/OpenRouter，不是只删 Key）；
  /// 正在使用它的成员切到剩余的第一个供应商，没有剩余则切自定义接口。
  /// 内置供应商删除后重启不复活，可从添加供应商的预置里重新添加。
  bool deleteProvider(String pid) {
    final p = providers[pid];
    if (p == null) return false;
    providers.remove(pid);
    if (pid == 'amd' || pid == 'openrouter') {
      deletedBuiltinProviders.add(pid);
    }
    fetchedModels.remove(pid);
    final fallback = providers.isNotEmpty ? providers.keys.first : 'custom';
    final fallbackModel = fallback == 'custom'
        ? null
        : (providers[fallback]!.modelPresets.isNotEmpty
            ? providers[fallback]!.modelPresets.first
            : null);
    void reassign(MemberConfig m) {
      m.providerId = fallback;
      if (fallback == 'custom') {
        m.customBaseUrl = '';
      } else if (fallbackModel != null) {
        m.model = fallbackModel;
      }
      statusMap.remove(m.id);
    }

    if (host.providerId == pid) reassign(host);
    for (final m in members) {
      if (m.providerId == pid) reassign(m);
    }
    storage.setJson('mmchat_fetched_models_v1', fetchedModels);
    _persistStatus();
    _persistConfig();
    notifyListeners();
    return true;
  }

  void saveProvider(String pid,
      {String? newKey, String? newBaseUrl, String? newName, String? newModel}) {
    final p = providers[pid];
    if (p == null) return;
    bool changedKey = false;
    if (newKey != null) {
      final k = newKey.trim();
      if (k != p.apiKey) {
        p.apiKey = k;
        changedKey = true;
      }
    }
    if (newBaseUrl != null) {
      final b = newBaseUrl.trim();
      p.baseUrl = b.isNotEmpty ? b : p.defaultBaseUrl;
    }
    if (newName != null && newName.trim().isNotEmpty) {
      p.name = newName.trim();
      p.shortName = p.name.substring(
          0, p.name.length >= 2 && RegExp(r'^[A-Za-z]').hasMatch(p.name) ? 2 : 1);
    }
    if (newModel != null && newModel.trim().isNotEmpty) {
      p.modelPresets = [
        newModel.trim(),
        ...p.modelPresets.where((e) => e != newModel.trim()),
      ];
    }
    if (changedKey) _invalidateProviderStatus(pid);
    _persistConfig();
    notifyListeners();
  }

  void deleteProviderKey(String pid) {
    final p = providers[pid];
    if (p == null) return;
    p.apiKey = '';
    _invalidateProviderStatus(pid);
    _persistConfig();
    notifyListeners();
  }

  /// 添加供应商弹窗里保存前先测：用填写的地址/Key/模型直接测，不落盘。
  /// 返回 null 表示连接成功，否则为错误信息。
  Future<String?> testProviderDraft({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) async {
    try {
      await ApiService.chatCompletion(
        baseUrl: baseUrl.trim(),
        apiKey: apiKey.trim(),
        model: model.trim(),
        providerId: 'custom',
        messages: const [
          {'role': 'user', 'content': '回复OK'}
        ],
        timeout: const Duration(seconds: 25),
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> testProvider(String pid) async {
    final p = providers[pid];
    if (p == null || p.apiKey.trim().isEmpty) {
      return '请先填写并保存 Key';
    }
    final related = members.where((m) => m.providerId == pid).toList();
    // 测供应商本身用其默认模型，不被某个成员的旧模型拖累
    final testModel = p.modelPresets.isNotEmpty
        ? p.modelPresets.first
        : (related.isNotEmpty ? related.first.model : host.model);
    try {
      await ApiService.chatCompletion(
        baseUrl: getEffectiveBaseUrl(pid),
        apiKey: p.apiKey,
        model: testModel,
        providerId: pid,
        messages: const [
          {'role': 'user', 'content': '回复OK'}
        ],
        timeout: const Duration(seconds: 25),
      );
      if (host.providerId == pid) _setEntityStatus('host', 'green');
      for (final m in members) {
        if (m.providerId == pid && m.independentKey.isEmpty) {
          _setEntityStatus(m.id, 'green');
        }
      }
      notifyListeners();
      return null;
    } catch (e) {
      if (host.providerId == pid) _setEntityStatus('host', 'red');
      for (final m in members) {
        if (m.providerId == pid && m.independentKey.isEmpty) {
          _setEntityStatus(m.id, 'red');
        }
      }
      notifyListeners();
      return e.toString();
    }
  }

  List<String> getModelOptions(String pid) {
    final p = providers[pid];
    if (p == null) return const [];
    final online = fetchedModels[pid];
    if (online != null && online.isNotEmpty) {
      // 预设（默认/常用免费模型）置顶，在线列表其余按字母序，避免被淹没。
      final rest = online.where((id) => !p.modelPresets.contains(id)).toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return [...p.modelPresets, ...rest];
    }
    return p.modelPresets;
  }

  /// 添加供应商编辑页保存前在线拉取模型：用填写的地址/Key，不落盘。
  Future<(List<String>, String?)> fetchModelsDraft({
    required String baseUrl,
    required String apiKey,
  }) async {
    try {
      final list = await ApiService.fetchModels(
        baseUrl: baseUrl.trim(),
        apiKey: apiKey.trim(),
        providerId: 'custom',
      );
      return (list, null);
    } catch (e) {
      return (<String>[], e.toString());
    }
  }

  Future<String?> refreshProviderModels(String pid) async {
    final p = providers[pid];
    if (p == null) return '供应商不存在';
    try {
      final list = await ApiService.fetchModels(
        baseUrl: getEffectiveBaseUrl(pid),
        apiKey: p.apiKey,
        providerId: pid,
      );
      fetchedModels[pid] = list;
      await storage.setJson('mmchat_fetched_models_v1', fetchedModels);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // 多群聊管理
  List<MemberConfig> groupMembers([GroupChat? g]) {
    final grp = g ?? activeGroup;
    if (grp.memberIds.isEmpty) return enabledMembers;
    return enabledMembers.where((m) => grp.memberIds.contains(m.id)).toList();
  }

  void setActiveGroup(String id) {
    if (!groups.any((g) => g.id == id)) return;
    activeGroupId = id;
    storage.setJson(StorageService.kActiveGroup, {'id': id});
    notifyListeners();
  }

  GroupChat createGroup(String name, List<String> memberIds) {
    final g = GroupChat(
      id: AppHelpers.genId('group'),
      name: name.trim().isEmpty ? '新群聊' : name.trim(),
      memberIds: List.of(memberIds),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    groups.add(g);
    activeGroupId = g.id;
    storage.setJson(StorageService.kActiveGroup, {'id': g.id});
    _persistGroups();
    notifyListeners();
    return g;
  }

  void renameGroup(String id, String name) {
    final g = groups.where((e) => e.id == id).firstOrNull;
    if (g == null || name.trim().isEmpty) return;
    g.name = name.trim();
    _persistGroups();
    notifyListeners();
  }

  void setGroupMembers(String id, List<String> memberIds) {
    final g = groups.where((e) => e.id == id).firstOrNull;
    if (g == null) return;
    g.memberIds = List.of(memberIds);
    _persistGroups();
    notifyListeners();
  }

  /// 删除某个群聊的全部聊天记录，群本身保留。
  bool clearGroupChat(String id) {
    final g = groups.where((e) => e.id == id).firstOrNull;
    if (g == null || g.msgs.isEmpty) return false;
    g.msgs = [];
    _persistGroups();
    notifyListeners();
    return true;
  }

  /// 删除与某位成员的单聊记录，成员本身保留。
  bool clearDmChat(String memberId) {
    final list = dmMsgs[memberId];
    if (list == null || list.isEmpty) return false;
    dmMsgs.remove(memberId);
    _persistDm();
    notifyListeners();
    return true;
  }

  /// 解散群聊：群与记录一并删除。解散最后一个群时自动新建一个空的默认群，
  /// 保证 App 始终有一个可用群聊，不会无处可去。
  bool deleteGroup(String id) {
    if (!groups.any((g) => g.id == id)) return false;
    groups.removeWhere((g) => g.id == id);
    if (groups.isEmpty) {
      groups = [
        GroupChat(
          id: AppHelpers.genId('group'),
          name: '群聊',
          memberIds: const [],
          createdAt: DateTime.now().millisecondsSinceEpoch,
        )
      ];
    }
    if (activeGroupId == id ||
        !groups.any((g) => g.id == activeGroupId)) {
      activeGroupId = groups.first.id;
      storage.setJson(StorageService.kActiveGroup, {'id': activeGroupId});
    }
    _persistGroups();
    notifyListeners();
    return true;
  }

  // Group Chat logic
  List<MemberConfig> _parseMentions(String text) {
    final candidates = [host, ...groupMembers()];
    final matched = <MemberConfig>[];
    for (final c in candidates) {
      final escaped = RegExp.escape(c.name);
      final reg = RegExp('@$escaped(?![A-Za-z0-9_])', caseSensitive: false);
      if (reg.hasMatch(text)) matched.add(c);
    }
    if (RegExp(r'@主持(?![\u4e00-\u9fa5A-Za-z0-9_])').hasMatch(text) &&
        !matched.any((e) => e.id == 'host')) {
      matched.add(host);
    }
    return matched;
  }

  /// 组装一条用户消息的 API content：文本 + 文本文件内容 + 图片（vision 格式）。
  /// 历史图片默认只发占位说明，避免每轮重复上传大图耗额度；最新一条发原图。
  dynamic _apiUserContent(ChatMessage m, {required bool includeImages}) {
    final buf = StringBuffer();
    final q = m.quote;
    if (q != null) {
      buf.write('【引用 ${q.senderName} 的消息】\n${q.excerpt}\n\n【我的回复】\n');
    }
    buf.write(m.content);
    for (final a in m.attachments.where((e) => !e.isImage)) {
      buf.write('\n\n【附件文件：${a.name}】\n${a.textContent}');
    }
    final images = m.attachments.where((e) => e.isImage).toList();
    if (images.isEmpty) return buf.toString();
    if (!includeImages) {
      for (final a in images) {
        buf.write('\n【图片附件：${a.name}（历史图片，未重复发送）】');
      }
      return buf.toString();
    }
    return [
      {
        'type': 'text',
        'text': buf.toString().trim().isEmpty ? '请看这张图片。' : buf.toString(),
      },
      for (final a in images)
        {
          'type': 'image_url',
          'image_url': {'url': a.dataUrl},
        },
    ];
  }

  List<Map<String, dynamic>> _buildGroupContext(
      List<ChatMessage> history, MemberConfig target) {
    final names = groupMembers().map((e) => e.name).join('、');
    final sys = target.isHost
        ? '你是主持人「${host.name}」，正在主持多模型群聊（成员：$names）。用简体中文简洁、中立、清晰地回答。'
        : '你是 ${target.name}，正在参加由「${host.name}」主持的多模型群聊（成员还有：$names）。请用简体中文直接、简洁、独立地回复用户。';

    final recent = history.where((m) => m.state == MsgState.done).toList();
    final slice = recent.length > 20 ? recent.sublist(recent.length - 20) : recent;

    final out = <Map<String, dynamic>>[
      {'role': 'system', 'content': sys}
    ];
    for (var i = 0; i < slice.length; i++) {
      final m = slice[i];
      if (m.role == 'user') {
        out.add({
          'role': 'user',
          'content': _apiUserContent(m, includeImages: i == slice.length - 1),
        });
      } else if (m.senderId == target.id) {
        out.add({'role': 'assistant', 'content': m.content});
      } else {
        out.add({'role': 'user', 'content': '[${m.senderName} 的观点]：${m.content}'});
      }
    }
    return out;
  }

  Future<void> sendGroupMessage(String rawText,
      {List<ChatAttachment> attachments = const [], QuoteRef? quote}) async {
    final text = rawText.trim();
    if (text.isEmpty && attachments.isEmpty) return;

    final mentioned = _parseMentions(text);
    final isTargeted = mentioned.isNotEmpty;
    final targets = isTargeted ? mentioned : groupMembers();
    if (targets.isEmpty) return;

    final userMsg = ChatMessage(
      id: AppHelpers.genId('u'),
      role: 'user',
      senderId: 'user',
      senderName: '我',
      content: text,
      ts: DateTime.now().millisecondsSinceEpoch,
      attachments: attachments,
      quote: quote,
    );
    final snapshot = [...groupMsgs, userMsg];
    groupMsgs.add(userMsg);

    final pending = <MapEntry<MemberConfig, ChatMessage>>[];
    for (final m in targets) {
      final p = ChatMessage(
        id: AppHelpers.genId('m'),
        role: 'assistant',
        senderId: m.id,
        senderName: m.name,
        state: MsgState.pending,
        ts: DateTime.now().millisecondsSinceEpoch,
      );
      groupMsgs.add(p);
      pending.add(MapEntry(m, p));
    }
    _persistGroup();
    notifyListeners();

    // Launch all calls strictly in parallel
    await Future.wait(pending.map((entry) async {
      final m = entry.key;
      final msg = entry.value;
      try {
        final reply = await ApiService.chatCompletion(
          baseUrl: getMemberBaseUrl(m),
          apiKey: getEffectiveKey(m),
          model: m.model,
          providerId: m.providerId,
          messages: _buildGroupContext(snapshot, m),
        );
        msg.state = MsgState.done;
        msg.content = reply;
        msg.error = '';
        msg.ts = DateTime.now().millisecondsSinceEpoch;
        _setEntityStatus(m.id, 'green');
        _recordStat(m.id);
      } catch (e) {
        msg.state = MsgState.error;
        msg.error = e.toString();
        msg.ts = DateTime.now().millisecondsSinceEpoch;
        if (getEffectiveKey(m).isNotEmpty) {
          _setEntityStatus(m.id, 'red');
        }
      }
      _persistGroup();
      notifyListeners();
    }));

    // Auto host summary on broadcast
    if (!isTargeted && hostSummaryEnabled) {
      final anyOk = pending.any((e) => e.value.state == MsgState.done);
      if (anyOk) {
        final hMsg = ChatMessage(
          id: AppHelpers.genId('h'),
          role: 'assistant',
          senderId: 'host',
          senderName: host.name,
          state: MsgState.pending,
          ts: DateTime.now().millisecondsSinceEpoch,
        );
        groupMsgs.add(hMsg);
        _persistGroup();
        notifyListeners();

        final digest = pending.map((e) {
          final m = e.key;
          final msg = e.value;
          return msg.state == MsgState.done
              ? '【${m.name}】\n${msg.content}'
              : '【${m.name}】未成功（${msg.error}）';
        }).join('\n\n');

        try {
          final sum = await ApiService.chatCompletion(
            baseUrl: getMemberBaseUrl(host),
            apiKey: getEffectiveKey(host),
            model: host.model,
            providerId: host.providerId,
            messages: [
              {
                'role': 'system',
                'content':
                    '你是主持人「${host.name}」。请用简体中文对各成员的回复做简短汇总点评（100-220字左右）：概括核心共识、指出关键分歧，并给出一句简洁建议。'
              },
              {
                'role': 'user',
                'content':
                    '用户问题：${quote == null ? '' : '（引用 ${quote.senderName}：${quote.excerpt}）'}$text\n\n各成员回复：\n$digest'
              }
            ],
          );
          hMsg.state = MsgState.done;
          hMsg.content = sum;
          hMsg.ts = DateTime.now().millisecondsSinceEpoch;
          _setEntityStatus('host', 'green');
          _recordStat('host');
        } catch (e) {
          hMsg.state = MsgState.done;
          hMsg.content = '（主持汇总暂未生成：$e）';
          hMsg.ts = DateTime.now().millisecondsSinceEpoch;
          if (getEffectiveKey(host).isNotEmpty) {
            _setEntityStatus('host', 'red');
          }
        }
        _persistGroup();
        notifyListeners();
      }
    }
  }

  Future<void> retryGroupMessage(String msgId) async {
    final idx = groupMsgs.indexWhere((e) => e.id == msgId);
    if (idx < 0) return;
    final msg = groupMsgs[idx];
    final m = getEntity(msg.senderId);
    if (m == null) return;
    msg.state = MsgState.pending;
    msg.error = '';
    notifyListeners();
    try {
      final reply = await ApiService.chatCompletion(
        baseUrl: getMemberBaseUrl(m),
        apiKey: getEffectiveKey(m),
        model: m.model,
        providerId: m.providerId,
        messages: _buildGroupContext(groupMsgs.sublist(0, idx), m),
      );
      msg.state = MsgState.done;
      msg.content = reply;
      msg.ts = DateTime.now().millisecondsSinceEpoch;
      _setEntityStatus(m.id, 'green');
      _recordStat(m.id);
    } catch (e) {
      msg.state = MsgState.error;
      msg.error = e.toString();
      if (getEffectiveKey(m).isNotEmpty) _setEntityStatus(m.id, 'red');
    }
    _persistGroup();
    notifyListeners();
  }

  // DM Logic
  List<ChatMessage> getDmList(String memberId) => dmMsgs[memberId] ?? [];

  List<Map<String, dynamic>> _buildDmContext(
      List<ChatMessage> history, MemberConfig m) {
    final sys = '你是 ${m.name}，正在与用户进行一对一单独对话。请用简体中文清晰、准确地回复。';
    final recent = history.where((e) => e.state == MsgState.done).toList();
    final slice = recent.length > 20 ? recent.sublist(recent.length - 20) : recent;
    return [
      {'role': 'system', 'content': sys},
      for (var i = 0; i < slice.length; i++)
        {
          'role': slice[i].role == 'user' ? 'user' : 'assistant',
          'content': slice[i].role == 'user'
              ? _apiUserContent(slice[i],
                  includeImages: i == slice.length - 1)
              : slice[i].content,
        },
    ];
  }

  Future<void> sendDmMessage(String memberId, String rawText,
      {List<ChatAttachment> attachments = const [], QuoteRef? quote}) async {
    final text = rawText.trim();
    final m = getEntity(memberId);
    if ((text.isEmpty && attachments.isEmpty) || m == null) return;

    final list = dmMsgs.putIfAbsent(memberId, () => []);
    final userMsg = ChatMessage(
      id: AppHelpers.genId('du'),
      role: 'user',
      senderId: 'user',
      senderName: '我',
      content: text,
      ts: DateTime.now().millisecondsSinceEpoch,
      attachments: attachments,
      quote: quote,
    );
    final snapshot = [...list, userMsg];
    final pMsg = ChatMessage(
      id: AppHelpers.genId('dm'),
      role: 'assistant',
      senderId: m.id,
      senderName: m.name,
      state: MsgState.pending,
      ts: DateTime.now().millisecondsSinceEpoch,
    );
    list.addAll([userMsg, pMsg]);
    _persistDm();
    notifyListeners();

    try {
      final reply = await ApiService.chatCompletion(
        baseUrl: getMemberBaseUrl(m),
        apiKey: getEffectiveKey(m),
        model: m.model,
        providerId: m.providerId,
        messages: _buildDmContext(snapshot, m),
      );
      pMsg.state = MsgState.done;
      pMsg.content = reply;
      pMsg.ts = DateTime.now().millisecondsSinceEpoch;
      _setEntityStatus(m.id, 'green');
      _recordStat(m.id);
    } catch (e) {
      pMsg.state = MsgState.error;
      pMsg.error = e.toString();
      if (getEffectiveKey(m).isNotEmpty) _setEntityStatus(m.id, 'red');
    }
    _persistDm();
    notifyListeners();
  }

  Future<void> retryDmMessage(String memberId, String msgId) async {
    final list = dmMsgs[memberId];
    final m = getEntity(memberId);
    if (list == null || m == null) return;
    final idx = list.indexWhere((e) => e.id == msgId);
    if (idx < 0) return;
    final pMsg = list[idx];
    pMsg.state = MsgState.pending;
    pMsg.error = '';
    notifyListeners();
    try {
      final reply = await ApiService.chatCompletion(
        baseUrl: getMemberBaseUrl(m),
        apiKey: getEffectiveKey(m),
        model: m.model,
        providerId: m.providerId,
        messages: _buildDmContext(list.sublist(0, idx), m),
      );
      pMsg.state = MsgState.done;
      pMsg.content = reply;
      pMsg.ts = DateTime.now().millisecondsSinceEpoch;
      _setEntityStatus(m.id, 'green');
      _recordStat(m.id);
    } catch (e) {
      pMsg.state = MsgState.error;
      pMsg.error = e.toString();
      if (getEffectiveKey(m).isNotEmpty) _setEntityStatus(m.id, 'red');
    }
    _persistDm();
    notifyListeners();
  }

  // Office Dispatch Logic
  void updateDispatchDraft({String? title, String? content}) {
    if (title != null) dispatchTitle = title;
    if (content != null) dispatchContent = content;
    notifyListeners();
  }

  void toggleDispatchMember(String id) {
    dispatchSelected[id] = !(dispatchSelected[id] ?? false);
    notifyListeners();
  }

  void setDispatchRole(String id, String role) {
    dispatchRoles[id] = role;
    notifyListeners();
  }

  Future<void> _persistCustomRoles() => storage.setJson(
      StorageService.kCustomRoles, customRoles.map((e) => e.toJson()).toList());

  void saveCustomRole(RolePreset role) {
    final i = customRoles.indexWhere((r) => r.id == role.id);
    if (i >= 0) { customRoles[i] = role; } else { customRoles.add(role); }
    _persistCustomRoles();
    notifyListeners();
  }

  void deleteCustomRole(String id) {
    customRoles.removeWhere((r) => r.id == id);
    _persistCustomRoles();
    notifyListeners();
  }


  static const _notifyChannel = MethodChannel('mmchat/notify');

  Future<void> _requestNotificationPermission() async {
    try { await _notifyChannel.invokeMethod('requestPermission'); } catch (_) {}
  }

  Future<void> _notifyTaskDone(TaskArchive task) async {
    try {
      await _notifyChannel.invokeMethod('show', {
        'id': task.id.hashCode & 0x7fffffff,
        'title': '翰林院 · 任务完成',
        'body': task.title,
      });
    } catch (_) {}
  }

  static const int maxConcurrentTasks = 5;
  int get runningTaskCount => tasks.where((t) => t.running).length;
  String lastDispatchError = '';

  /// 派发任务：立即返回、后台并行执行，可连续派发多单（上限 maxConcurrentTasks 单同时跑）。
  Future<TaskArchive?> submitDispatch() async {
    final title = dispatchTitle.trim();
    final content = dispatchContent.trim();
    final selected =
        enabledMembers.where((m) => dispatchSelected[m.id] == true).toList();
    if (title.isEmpty ||
        (content.isEmpty && dispatchAttachments.isEmpty) ||
        selected.isEmpty) {
      return null;
    }
    if (runningTaskCount >= maxConcurrentTasks) {
      lastDispatchError = '同时最多跑 $maxConcurrentTasks 单，等一单完成再派';
      notifyListeners();
      return null;
    }
    lastDispatchError = '';

    final task = TaskArchive(
      id: AppHelpers.genId('task'),
      title: title,
      content: content,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      running: true,
      attachments: List.of(dispatchAttachments),
      results: selected
          .map((m) => TaskResultItem(
                memberId: m.id,
                memberName: m.name,
                role: dispatchRoles[m.id] ?? kRolePresets.first.name,
                state: MsgState.pending,
              ))
          .toList(),
    );

    tasks.insert(0, task);
    dispatchTitle = '';
    dispatchContent = '';
    dispatchAttachments = [];
    _persistTasks();
    notifyListeners();
    unawaited(_runTask(task));
    return task;
  }

  dynamic _taskUserContent(TaskArchive task) {
    final body = task.content.isEmpty ? '请结合附件完成任务。' : task.content;
    return _apiUserContent(
      ChatMessage(
        id: task.id,
        role: 'user',
        senderId: 'user',
        senderName: '001',
        content: '任务标题：${task.title}\n\n任务内容：\n$body',
        ts: task.createdAt,
        attachments: task.attachments,
      ),
      includeImages: true,
    );
  }

  Future<void> _runMemberSlot(TaskArchive task, TaskResultItem slot) async {
    final m = getEntity(slot.memberId);
    slot.state = MsgState.pending;
    slot.error = '';
    slot.startedAt = DateTime.now().millisecondsSinceEpoch;
    slot.finishedAt = 0;
    _persistTasks();
    notifyListeners();
    if (m == null) {
      slot.state = MsgState.error;
      slot.error = '成员已删除，无法执行';
      slot.finishedAt = DateTime.now().millisecondsSinceEpoch;
      _persistTasks();
      notifyListeners();
      return;
    }
    final preset = roleByName(slot.role);
    final sys = preset != null
        ? '你是 ${m.name}，本次派活任务你担任「${preset.name}」角色。\n${preset.promptText}\n请严格按上述角色定义，用简体中文作答；只做本角色的事，不越界。'
        : '你是 ${m.name}，本次派活任务你负责「${slot.role}」视角。请围绕该视角用简体中文输出结构清晰的观点。';
    try {
      final reply = await ApiService.chatCompletion(
        baseUrl: getMemberBaseUrl(m),
        apiKey: getEffectiveKey(m),
        model: m.model,
        providerId: m.providerId,
        messages: [
          {'role': 'system', 'content': sys},
          {'role': 'user', 'content': _taskUserContent(task)},
        ],
      );
      slot.state = MsgState.done;
      slot.content = reply;
      slot.error = '';
      _setEntityStatus(m.id, 'green');
      _recordStat(m.id);
    } catch (e) {
      slot.state = MsgState.error;
      slot.error = e.toString();
      if (getEffectiveKey(m).isNotEmpty) _setEntityStatus(m.id, 'red');
    }
    slot.finishedAt = DateTime.now().millisecondsSinceEpoch;
    _persistTasks();
    notifyListeners();
  }

  Future<void> _runHostSummary(TaskArchive task) async {
    task.hostSummary = TaskResultItem(
      memberId: 'host',
      memberName: host.name,
      role: '主持汇总裁定',
      state: MsgState.pending,
      startedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _persistTasks();
    notifyListeners();

    final digest = task.results.map((r) {
      return r.state == MsgState.done
          ? '【${r.memberName} · ${r.role}】\n${r.content}'
          : '【${r.memberName} · ${r.role}】未完成（${r.error}）';
    }).join('\n\n');
    final attachNote = task.attachments.isEmpty
        ? ''
        : '\n附件：${task.attachments.map((a) => a.name).join('、')}';

    try {
      final sum = await ApiService.chatCompletion(
        baseUrl: getMemberBaseUrl(host),
        apiKey: getEffectiveKey(host),
        model: host.model,
        providerId: host.providerId,
        messages: [
          {
            'role': 'system',
            'content':
                '你是主持人「${host.name}」。请对以下多角色并行的任务结果进行汇总裁定：1) 核心共识；2) 关键分歧或盲点；3) 最终裁定与下一步建议。用简体中文简洁输出。'
          },
          {
            'role': 'user',
            'content':
                '任务标题：${task.title}\n任务内容：${task.content}$attachNote\n\n各成员结果：\n$digest'
          }
        ],
      );
      task.hostSummary!.state = MsgState.done;
      task.hostSummary!.content = sum;
      task.hostSummary!.error = '';
      _setEntityStatus('host', 'green');
      _recordStat('host');
    } catch (e) {
      task.hostSummary!.state = MsgState.error;
      task.hostSummary!.error = e.toString();
      if (getEffectiveKey(host).isNotEmpty) _setEntityStatus('host', 'red');
    }
    task.hostSummary!.finishedAt = DateTime.now().millisecondsSinceEpoch;
    _persistTasks();
    notifyListeners();
  }

  void _finishTask(TaskArchive task) {
    task.running = false;
    _persistTasks();
    notifyListeners();
    unawaited(_notifyTaskDone(task));
  }

  Future<void> _runTask(TaskArchive task) async {
    await Future.wait(
        task.results.map((slot) => _runMemberSlot(task, slot)));
    await _runHostSummary(task);
    _finishTask(task);
  }

  TaskArchive? _taskById(String id) =>
      tasks.where((t) => t.id == id).firstOrNull;

  /// 真重试单个失败成员：重新调用该成员，完成后重新汇总。
  Future<bool> retryTaskResult(String taskId, String memberId) async {
    final task = _taskById(taskId);
    if (task == null) return false;
    final slot =
        task.results.where((r) => r.memberId == memberId).firstOrNull;
    if (slot == null || slot.state == MsgState.pending) return false;
    if (!task.running && runningTaskCount >= maxConcurrentTasks) {
      lastDispatchError = '同时最多跑 $maxConcurrentTasks 单，等一单完成再重试';
      notifyListeners();
      return false;
    }
    task.running = true;
    slot.content = '';
    _persistTasks();
    notifyListeners();
    await _runMemberSlot(task, slot);
    await _runHostSummary(task);
    _finishTask(task);
    return true;
  }

  /// 真重试主持汇总。
  Future<bool> retryTaskHostSummary(String taskId) async {
    final task = _taskById(taskId);
    if (task == null || task.hostSummary?.state == MsgState.pending) {
      return false;
    }
    if (!task.running && runningTaskCount >= maxConcurrentTasks) {
      lastDispatchError = '同时最多跑 $maxConcurrentTasks 单，等一单完成再重试';
      notifyListeners();
      return false;
    }
    task.running = true;
    _persistTasks();
    notifyListeners();
    await _runHostSummary(task);
    _finishTask(task);
    return true;
  }

  /// 真重试全部失败项（成员并行，汇总最后重跑）。
  Future<bool> retryAllFailedTask(String taskId) async {
    final task = _taskById(taskId);
    if (task == null || task.running) return false;
    final failed =
        task.results.where((r) => r.state == MsgState.error).toList();
    final hostFailed = task.hostSummary?.state == MsgState.error;
    if (failed.isEmpty && !hostFailed) return false;
    if (runningTaskCount >= maxConcurrentTasks) {
      lastDispatchError = '同时最多跑 $maxConcurrentTasks 单，等一单完成再重试';
      notifyListeners();
      return false;
    }
    task.running = true;
    for (final slot in failed) {
      slot.content = '';
    }
    _persistTasks();
    notifyListeners();
    if (failed.isNotEmpty) {
      await Future.wait(failed.map((slot) => _runMemberSlot(task, slot)));
    }
    await _runHostSummary(task);
    _finishTask(task);
    return true;
  }

  bool deleteTask(String id) {
    final t = tasks.where((e) => e.id == id).firstOrNull;
    if (t == null || t.running) return false;
    tasks.removeWhere((t) => t.id == id);
    _persistTasks();
    notifyListeners();
    return true;
  }

  void clearAllChats() {
    for (final g in groups) { g.msgs = []; }
    dmMsgs = {};
    _persistGroup();
    _persistDm();
    notifyListeners();
  }

  Future<bool> shareMarkdownFile(String fileName, String content) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(content);
      await Share.shareXFiles([XFile(file.path)], text: fileName);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> exportAllChats() async {
    final buf = StringBuffer()
      ..writeln('# 多模型群聊导出记录')
      ..writeln('导出时间：${DateTime.now()}')
      ..writeln()
      ..writeln('## 群聊记录');
    for (final g in groups) {
      buf..writeln()..writeln('### 群聊：${g.name}');
      for (final m in g.msgs) {
      buf
        ..writeln()
        ..writeln('**${m.senderName}** (${AppHelpers.formatDateTime(m.ts)}):')
        ..writeln(m.state == MsgState.done ? m.content : '（${m.error}）');
      for (final a in m.attachments) {
        buf.writeln('（附件：${a.name}）');
      }
      }
    }
    for (final entry in dmMsgs.entries) {
      if (entry.value.isEmpty) continue;
      final name = getEntity(entry.key)?.name ?? entry.key;
      buf
        ..writeln()
        ..writeln('## 单聊：$name');
      for (final m in entry.value) {
        buf
          ..writeln()
          ..writeln('**${m.senderName}** (${AppHelpers.formatDateTime(m.ts)}):')
          ..writeln(m.state == MsgState.done ? m.content : '（${m.error}）');
      }
    }
    return shareMarkdownFile('多模型群聊记录-${AppHelpers.todayKey()}.md', buf.toString());
  }

  Future<bool> exportTask(TaskArchive t) async {
    final buf = StringBuffer()
      ..writeln('# ${t.title}')
      ..writeln()
      ..writeln('- 时间：${AppHelpers.formatDateTime(t.createdAt)}')
      ..writeln()
      ..writeln('## 任务内容')
      ..writeln(t.content);
    for (final a in t.attachments) {
      buf.writeln('（附件：${a.name}）');
    }
    if (t.hostSummary != null && t.hostSummary!.content.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## 主持汇总裁定（${host.name}）')
        ..writeln(t.hostSummary!.content);
    }
    buf
      ..writeln()
      ..writeln('## 各成员结果');
    for (final r in t.results) {
      buf
        ..writeln()
        ..writeln('### ${r.memberName} · ${r.role}')
        ..writeln(r.state == MsgState.done ? r.content : '（未完成：${r.error}）');
    }
    final safe = t.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return shareMarkdownFile('$safe.md', buf.toString());
  }

  // ---- 一键备份：导出/导入全部本地数据（换包名迁移用）----
  static const String kBackupApp = 'hanlin';
  static const int kBackupFormat = 1;

  /// 导出全部数据为 JSON 备份文件并分享。文件含 API Key，只应自己保管。
  Future<bool> exportBackup() async {
    // 先把内存状态落盘，保证备份是最新
    await _persistConfig();
    await _persistGroups();
    await _persistDm();
    await _persistTasks();
    await _persistStats();
    await _persistStatus();
    await storage.setJson(StorageService.kActiveGroup, {'id': activeGroupId});
    final data = <String, dynamic>{};
    for (final k in StorageService.allKeys) {
      final v = storage.getRawJson(k);
      if (v != null) data[k] = v;
    }
    final backup = {
      'app': kBackupApp,
      'format': kBackupFormat,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': data,
    };
    final name = 'hanlin-backup-${AppHelpers.todayKey()}.json';
    return shareMarkdownFile(name, jsonEncode(backup));
  }

  /// 选备份文件并校验。取消返回 null；格式不对抛 FormatException（人话）。
  Future<Map<String, dynamic>?> pickBackupFile() async {
    const channel = MethodChannel('mmchat/files');
    final picked = await channel.invokeListMethod<dynamic>('pickFiles');
    if (picked == null || picked.isEmpty) return null;
    final item = picked.first;
    if (item is! Map) throw const FormatException('没读到文件内容，请重新选择');
    final b64 = item['base64']?.toString() ?? '';
    if (b64.isEmpty) throw const FormatException('文件是空的，请重新选择');
    final String text;
    try {
      text = utf8.decode(base64Decode(b64));
    } catch (_) {
      throw const FormatException('这不是翰林院备份文件（读不出文本）');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      throw const FormatException('这不是翰林院备份文件（JSON 损坏或文件过大被截断）');
    }
    if (decoded is! Map) {
      throw const FormatException('这不是翰林院备份文件');
    }
    final backup = Map<String, dynamic>.from(decoded);
    if (backup['app'] != kBackupApp || backup['data'] is! Map) {
      throw const FormatException('这不是翰林院备份文件，请选 hanlin-backup 开头的 JSON');
    }
    final fmt = (backup['format'] as num?)?.toInt() ?? 0;
    if (fmt > kBackupFormat) {
      throw const FormatException('备份文件版本比当前 App 新，请先升级 App 再导入');
    }
    final data = Map<String, dynamic>.from(backup['data'] as Map);
    if (!data.containsKey(StorageService.kConfig)) {
      throw const FormatException('备份文件不完整（缺供应商与成员配置）');
    }
    return backup;
  }

  /// 备份内容摘要（导入确认弹窗用）。
  String backupSummary(Map<String, dynamic> backup) {
    final data = Map<String, dynamic>.from(backup['data'] as Map);
    final cfg = data[StorageService.kConfig] is Map
        ? Map<String, dynamic>.from(data[StorageService.kConfig] as Map)
        : const <String, dynamic>{};
    final providers = cfg['providers'] is Map ? (cfg['providers'] as Map).length : 0;
    final members = cfg['members'] is List ? (cfg['members'] as List).length : 0;
    final groupsN = data[StorageService.kGroups] is List
        ? (data[StorageService.kGroups] as List).length : 0;
    final tasksN = data[StorageService.kTasks] is List
        ? (data[StorageService.kTasks] as List).length : 0;
    final at = backup['exportedAt']?.toString() ?? '';
    final when = at.length >= 16 ? at.substring(0, 16).replaceFirst('T', ' ') : at;
    return '导出时间 $when\n供应商 $providers 个 · 成员 $members 位 · 群聊 $groupsN 个 · 派活存档 $tasksN 条\n含 API Key、单聊与自定义角色。导入将覆盖当前全部数据。';
  }

  /// 应用备份：覆盖全部本地数据并重载状态。
  Future<void> applyBackup(Map<String, dynamic> backup) async {
    final data = Map<String, dynamic>.from(backup['data'] as Map);
    for (final k in StorageService.allKeys) {
      if (data.containsKey(k) && data[k] != null) {
        await storage.setJson(k, data[k] as Object);
      } else {
        await storage.removeKey(k);
      }
    }
    // 重载：回默认再叠加备份（与冷启动同一路径，pending 自动恢复为中断）
    themeMode = ThemeMode.system;
    hostSummaryEnabled = true;
    deletedBuiltinProviders = {};
    groups = [];
    dmMsgs = {};
    tasks = [];
    customRoles = [];
    fetchedModels = {};
    statsByMember = {};
    statusMap = {};
    dispatchTitle = '';
    dispatchContent = '';
    dispatchAttachments = [];
    _initDefaults();
    _loadSaved();
    _ensureTodayStats();
    dispatchSelected = {};
    dispatchRoles = {};
    for (var i = 0; i < members.length; i++) {
      dispatchSelected[members[i].id] = members[i].enabled;
      dispatchRoles[members[i].id] = kRolePresets[i % kRolePresets.length].name;
    }
    notifyListeners();
  }
}
