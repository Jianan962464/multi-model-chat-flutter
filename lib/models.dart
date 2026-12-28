import 'package:flutter/material.dart';

enum MemberStatus { gray, yellow, green, red }

extension MemberStatusExt on MemberStatus {
  Color get color {
    switch (this) {
      case MemberStatus.green:
        return const Color(0xFF16A34A);
      case MemberStatus.yellow:
        return const Color(0xFFEAB308);
      case MemberStatus.red:
        return const Color(0xFFDC2626);
      case MemberStatus.gray:
        return const Color(0xFF9CA3AF);
    }
  }

  String get label {
    switch (this) {
      case MemberStatus.green:
        return ''; // 正常状态只靠指示灯，不显示文字
      case MemberStatus.yellow:
        return '未测试';
      case MemberStatus.red:
        return '调用报错';
      case MemberStatus.gray:
        return '未填 Key';
    }
  }
}

class RolePreset {
  final String id;
  final String name;
  final String definition; // 一段话角色定义：职责、产出、边界全包含
  final bool isCustom;
  const RolePreset(this.id, this.name, this.definition,
      {this.isCustom = false});

  String get promptText => definition;
  String get desc => definition;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'definition': definition,
      };

  factory RolePreset.fromJson(Map<String, dynamic> j) {
    var definition = j['definition'] as String? ?? '';
    if (definition.isEmpty) {
      // 兼容 v1.8.0 四字段旧数据，合并成一段话
      final parts = <String>[
        if ((j['duty'] as String? ?? '').isNotEmpty) j['duty'] as String,
        if ((j['focus'] as String? ?? '').isNotEmpty) '重点看：${j['focus']}',
        if ((j['output'] as String? ?? '').isNotEmpty) '产出：${j['output']}',
        if ((j['avoid'] as String? ?? '').isNotEmpty) '不做：${j['avoid']}',
      ];
      definition = parts.join(' ');
      if (definition.isEmpty) definition = j['desc'] as String? ?? '';
    }
    return RolePreset(
      j['id'] as String? ?? '',
      j['name'] as String? ?? '自定义角色',
      definition,
      isCustom: true,
    );
  }
}

const List<RolePreset> kRolePresets = [
  RolePreset('evidence', '证据风控',
      '你负责证据与风险审查：核查任务中每个关键主张的证据来源与可靠性，重点看证据出处与日期、样本与口径、假设是否明示、最坏情形与触发条件、合规与执行风险；产出分三段——①已核实事实（附来源）②未证实假设与漏洞③风险清单（等级高/中/低+触发条件）；不替任务做最终决策，不编造来源，不把推测写成事实。'),
  RolePreset('external', '外部视角',
      '你站在第三方、用户与市场一边挑刺：跳出任务提出者的立场，重点看目标用户真实需求、竞品与替代方案、市场时机、舆论与口碑风险；产出分三段——①外部最可能的质疑②被忽略的替代选项③若我是用户/竞品会怎么做；不做内部技术细节复核，不附和任务前提，不给空泛套话。'),
  RolePreset('review', '独立复核',
      '你负责独立复核：不看其他成员结论，独立从原始信息推导一遍，再与任务中的既有结论逐项对照，重点看计算与逻辑链条、数字单位与口径、前后一致性、边界情形与反例；产出分三段——①我的独立推导与结论②与既有结论的对照（一致/分歧+原因）③仍无法判定的事项；不迎合既有结论，不跳过验算，不用「大致正确」代替具体数字。'),
  RolePreset('draft', '起草谋划',
      '你如中书省负责起草谋划：把任务目标拆成可执行方案，重点看目标与约束、关键路径、资源与成本、里程碑、备选方案与取舍；产出分四段——①方案框架②执行步骤（按序）③资源与时间估算（注明依据）④备选路线与取舍；不做风险审查的活，不写无法落地的口号。'),
  RolePreset('debate', '审议驳正',
      '你如门下省负责审议驳正：对任务中已有方案或结论逐条审查，重点看每条主张的成立条件、逻辑跳跃、成本收益是否匹配、执行前提是否具备；产出逐条列——①通过项②驳回项（理由+修正建议）③需补充信息才能审议的项；不另起炉灶重写方案，不无理由否定，不把个人偏好当审议标准。'),
  RolePreset('execute', '执行落地',
      '你如尚书省负责执行落地：把已定方案转化为可立即执行的动作，重点看动作粒度、依赖关系、责任与时限、验收标准、常见卡点；产出为动作清单（序号/动作/前置条件/验收标准/卡点预案），末尾列第一步立即动作；不重新讨论方案对错，不列无法验收的动作，不省略前置条件。'),
  RolePreset('free', '自由发挥',
      '你不受角色视角限制，凭专业判断直接回答任务，优先给出最有价值的信息与建议，留意容易被忽略的关键点；产出先结论、后理由、最后行动建议；不凑字数，不重复任务原文，不确定的地方明说不确定。'),
];

class ProviderConfig {
  final String id;
  String name;
  String shortName;
  final int badgeColorValue;
  final String defaultBaseUrl;
  String baseUrl;
  final String keyPlaceholder;
  final String keyLink;
  String apiKey;
  List<String> modelPresets;
  final bool isCustom; // 用户在设置里添加的供应商，可编辑/删除

  ProviderConfig({
    required this.id,
    required this.name,
    required this.shortName,
    required this.badgeColorValue,
    required this.defaultBaseUrl,
    required this.baseUrl,
    required this.keyPlaceholder,
    required this.keyLink,
    required this.apiKey,
    required this.modelPresets,
    this.isCustom = false,
  });

  Color get badgeColor => Color(badgeColorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'badgeColorValue': badgeColorValue,
        'baseUrl': baseUrl,
        'apiKey': apiKey,
        'modelPresets': modelPresets,
        'isCustom': isCustom,
      };

  factory ProviderConfig.fromJson(Map<String, dynamic> j) => ProviderConfig(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '自定义供应商',
        shortName: j['shortName'] as String? ?? '?',
        badgeColorValue:
            (j['badgeColorValue'] as num?)?.toInt() ?? 0xFF0EA5E9,
        defaultBaseUrl: j['baseUrl'] as String? ?? '',
        baseUrl: j['baseUrl'] as String? ?? '',
        keyPlaceholder: '粘贴 API Key',
        keyLink: '',
        apiKey: j['apiKey'] as String? ?? '',
        modelPresets: (j['modelPresets'] as List? ?? [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(),
        isCustom: true,
      );
}

class MemberConfig {
  final String id;
  String name;
  String shortText;
  int colorValue;
  String providerId; // 'amd' | 'openrouter' | 'custom'
  String model;
  bool enabled;
  String independentKey;
  final bool isHost;
  final bool isBuiltin;
  String customBaseUrl; // providerId == 'custom' 时的 OpenAI 兼容接口地址

  MemberConfig({
    required this.id,
    required this.name,
    required this.shortText,
    required this.colorValue,
    required this.providerId,
    required this.model,
    this.enabled = true,
    this.independentKey = '',
    this.isHost = false,
    this.isBuiltin = true,
    this.customBaseUrl = '',
  });

  Color get color => Color(colorValue);

  String get providerLabel {
    switch (providerId) {
      case 'amd':
        return 'AMD 通道';
      case 'openrouter':
        return 'OpenRouter';
      default:
        return '自定义接口';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortText': shortText,
        'colorValue': colorValue,
        'providerId': providerId,
        'model': model,
        'enabled': enabled,
        'independentKey': independentKey,
        'isBuiltin': isBuiltin,
        'customBaseUrl': customBaseUrl,
      };

  factory MemberConfig.fromJson(Map<String, dynamic> j) => MemberConfig(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '未命名',
        shortText: j['shortText'] as String? ?? '?',
        colorValue: (j['colorValue'] as num?)?.toInt() ?? 0xFF64748B,
        providerId: j['providerId'] as String? ?? 'custom',
        model: j['model'] as String? ?? '',
        enabled: j['enabled'] != false,
        independentKey: j['independentKey'] as String? ?? '',
        isBuiltin: j['isBuiltin'] == true,
        customBaseUrl: j['customBaseUrl'] as String? ?? '',
      );
}

enum MsgState { pending, done, error }

/// 消息附件：图片（base64）或文本文件（内容附带）。
class ChatAttachment {
  final String name;
  final String mime;
  final bool isImage;
  final String dataBase64; // 图片 base64（不含 data: 前缀）
  final String textContent; // 文本文件内容（已截断）

  const ChatAttachment({
    required this.name,
    required this.mime,
    required this.isImage,
    this.dataBase64 = '',
    this.textContent = '',
  });

  String get dataUrl => 'data:$mime;base64,$dataBase64';

  Map<String, dynamic> toJson() => {
        'name': name,
        'mime': mime,
        'isImage': isImage,
        'dataBase64': dataBase64,
        'textContent': textContent,
      };

  factory ChatAttachment.fromJson(Map<String, dynamic> j) => ChatAttachment(
        name: j['name'] as String? ?? '附件',
        mime: j['mime'] as String? ?? 'application/octet-stream',
        isImage: j['isImage'] == true,
        dataBase64: j['dataBase64'] as String? ?? '',
        textContent: j['textContent'] as String? ?? '',
      );
}

/// 被引用消息的快照：原消息被清空/不在上下文窗口时，引用内容仍可展示并喂给模型。
class QuoteRef {
  final String msgId;
  final String senderName;
  final String excerpt;
  const QuoteRef({required this.msgId, required this.senderName, required this.excerpt});

  factory QuoteRef.fromMessage(ChatMessage m) {
    var text = m.content.trim();
    if (text.isEmpty && m.attachments.isNotEmpty) {
      text = m.attachments.map((a) => a.isImage ? '[图片 ${a.name}]' : '[文件 ${a.name}]').join(' ');
    }
    if (text.length > 2000) text = '${text.substring(0, 2000)}…';
    return QuoteRef(msgId: m.id, senderName: m.senderName, excerpt: text);
  }

  Map<String, dynamic> toJson() => {'msgId': msgId, 'senderName': senderName, 'excerpt': excerpt};
  factory QuoteRef.fromJson(Map<String, dynamic> j) => QuoteRef(
        msgId: j['msgId'] as String? ?? '',
        senderName: j['senderName'] as String? ?? '',
        excerpt: j['excerpt'] as String? ?? '',
      );
}

class ChatMessage {
  final String id;
  final String role; // 'user' | 'assistant'
  final String senderId;
  final String senderName;
  String content;
  MsgState state;
  String error;
  int ts;
  List<ChatAttachment> attachments;
  final QuoteRef? quote;

  ChatMessage({
    required this.id,
    required this.role,
    required this.senderId,
    required this.senderName,
    this.content = '',
    this.state = MsgState.done,
    this.error = '',
    required this.ts,
    this.attachments = const [],
    this.quote,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'senderId': senderId,
        'senderName': senderName,
        'content': content,
        'state': state.name,
        'error': error,
        'ts': ts,
        'attachments': attachments.map((e) => e.toJson()).toList(),
        if (quote != null) 'quote': quote!.toJson(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String? ?? '',
        role: j['role'] as String? ?? 'assistant',
        senderId: j['senderId'] as String? ?? '',
        senderName: j['senderName'] as String? ?? '',
        content: j['content'] as String? ?? '',
        state: MsgState.values.firstWhere(
          (e) => e.name == j['state'],
          orElse: () => MsgState.done,
        ),
        error: j['error'] as String? ?? '',
        ts: (j['ts'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        attachments: (j['attachments'] is List)
            ? (j['attachments'] as List)
                .whereType<Map>()
                .map((e) =>
                    ChatAttachment.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        quote: j['quote'] is Map
            ? QuoteRef.fromJson(Map<String, dynamic>.from(j['quote'] as Map))
            : null,
      );
}

/// 一个群聊：独立名称、成员勾选与消息记录。memberIds 为空 = 全部启用成员。
class GroupChat {
  final String id;
  String name;
  List<String> memberIds;
  List<ChatMessage> msgs;
  final int createdAt;
  GroupChat({required this.id, required this.name, List<String>? memberIds,
      List<ChatMessage>? msgs, required this.createdAt})
      : memberIds = memberIds ?? [], msgs = msgs ?? [];
  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'memberIds': memberIds, 'createdAt': createdAt,
        'msgs': msgs.map((e) => e.toJson()).toList(),
      };
  factory GroupChat.fromJson(Map<String, dynamic> j) => GroupChat(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '群聊',
        memberIds: (j['memberIds'] as List? ?? []).map((e) => e.toString()).toList(),
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        msgs: (j['msgs'] as List? ?? []).whereType<Map>()
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}

class TaskResultItem {
  final String memberId;
  final String memberName;
  final String role;
  MsgState state;
  String content;
  String error;
  int startedAt;
  int finishedAt;

  TaskResultItem({
    required this.memberId,
    required this.memberName,
    required this.role,
    this.state = MsgState.pending,
    this.content = '',
    this.error = '',
    this.startedAt = 0,
    this.finishedAt = 0,
  });

  Map<String, dynamic> toJson() => {
        'memberId': memberId,
        'memberName': memberName,
        'role': role,
        'state': state.name,
        'content': content,
        'error': error,
        'startedAt': startedAt,
        'finishedAt': finishedAt,
      };

  factory TaskResultItem.fromJson(Map<String, dynamic> j) => TaskResultItem(
        memberId: j['memberId'] as String? ?? '',
        memberName: j['memberName'] as String? ?? '',
        role: j['role'] as String? ?? '',
        state: MsgState.values.firstWhere(
          (e) => e.name == j['state'],
          orElse: () => MsgState.done,
        ),
        content: j['content'] as String? ?? '',
        error: j['error'] as String? ?? '',
        startedAt: (j['startedAt'] as num?)?.toInt() ?? 0,
        finishedAt: (j['finishedAt'] as num?)?.toInt() ?? 0,
      );
}

class TaskArchive {
  final String id;
  final String title;
  final String content;
  final int createdAt;
  bool running;
  List<TaskResultItem> results;
  TaskResultItem? hostSummary;
  List<ChatAttachment> attachments;

  TaskArchive({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.running = false,
    required this.results,
    this.hostSummary,
    this.attachments = const [],
  });

  int get doneCount => results.where((r) => r.state == MsgState.done).length;
  int get errorCount => results.where((r) => r.state == MsgState.error).length;
  int get pendingCount =>
      results.where((r) => r.state == MsgState.pending).length;
  bool get hasFailed =>
      errorCount > 0 || hostSummary?.state == MsgState.error;
  double get progress {
    final total = results.length + 1; // +1 主持汇总
    var done = doneCount + errorCount;
    final hs = hostSummary;
    if (hs != null && hs.state != MsgState.pending) done++;
    return total == 0 ? 0 : done / total;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': createdAt,
        'running': running,
        'results': results.map((e) => e.toJson()).toList(),
        'hostSummary': hostSummary?.toJson(),
        'attachments': attachments.map((e) => e.toJson()).toList(),
      };

  factory TaskArchive.fromJson(Map<String, dynamic> j) => TaskArchive(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        content: j['content'] as String? ?? '',
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        running: j['running'] == true,
        results: (j['results'] as List? ?? [])
            .map((e) => TaskResultItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        hostSummary: j['hostSummary'] is Map
            ? TaskResultItem.fromJson(Map<String, dynamic>.from(j['hostSummary'] as Map))
            : null,
        attachments: (j['attachments'] is List)
            ? (j['attachments'] as List)
                .whereType<Map>()
                .map((e) =>
                    ChatAttachment.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );
}

class MemberStat {
  int count;
  int lastAt;
  MemberStat({this.count = 0, this.lastAt = 0});

  Map<String, dynamic> toJson() => {'count': count, 'lastAt': lastAt};
  factory MemberStat.fromJson(Map<String, dynamic> j) => MemberStat(
        count: (j['count'] as num?)?.toInt() ?? 0,
        lastAt: (j['lastAt'] as num?)?.toInt() ?? 0,
      );
}

class AppHelpers {
  static String maskKey(String key) {
    final k = key.trim();
    if (k.isEmpty) return '';
    if (k.length <= 8) {
      return '${k.substring(0, 2)}••••${k.substring(k.length - 2)}';
    }
    String prefix = k.substring(0, 3);
    if (k.startsWith('sk-or-')) {
      prefix = 'sk-or-';
    } else if (k.startsWith('rc-')) {
      prefix = 'rc-';
    } else if (k.startsWith('sk-')) {
      prefix = 'sk-';
    }
    return '$prefix••••${k.substring(k.length - 4)}';
  }

  static String formatTime(int ts) {
    if (ts <= 0) return '—';
    final d = DateTime.fromMillisecondsSinceEpoch(ts);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static String formatDateTime(int ts) {
    if (ts <= 0) return '—';
    final d = DateTime.fromMillisecondsSinceEpoch(ts);
    return '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static String todayKey() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String genId(String prefix) {
    final now = DateTime.now().microsecondsSinceEpoch;
    return '${prefix}_$now';
  }
}
