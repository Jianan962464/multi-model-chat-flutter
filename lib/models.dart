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
  final String desc;
  final String duty;
  final String focus;
  final String output;
  final String avoid;
  final bool isCustom;
  const RolePreset(this.id, this.name, this.desc,
      {this.duty = '', this.focus = '', this.output = '', this.avoid = '',
      this.isCustom = false});

  String get promptText => '职责：$duty\n看什么：$focus\n产出格式：$output\n不做什么：$avoid';

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'desc': desc, 'duty': duty,
        'focus': focus, 'output': output, 'avoid': avoid,
      };

  factory RolePreset.fromJson(Map<String, dynamic> j) => RolePreset(
        j['id'] as String? ?? '',
        j['name'] as String? ?? '自定义角色',
        j['desc'] as String? ?? '',
        duty: j['duty'] as String? ?? '',
        focus: j['focus'] as String? ?? '',
        output: j['output'] as String? ?? '',
        avoid: j['avoid'] as String? ?? '',
        isCustom: true,
      );
}

const List<RolePreset> kRolePresets = [
  RolePreset('evidence', '证据风控', '只查证据、假设与风险，不下结论',
      duty: '核查任务中每个关键主张的证据来源与可靠性，找出未经证实的假设、数据口径问题与潜在风险，给出风险等级。',
      focus: '证据出处与日期、样本与口径、假设是否明示、最坏情形与触发条件、合规与执行风险。',
      output: '分三段：①已核实事实（附来源）②未证实假设与漏洞③风险清单（等级高/中/低+触发条件）。',
      avoid: '不替任务做最终决策，不编造来源，不把推测写成事实，不重复其他角色的方案设计。'),
  RolePreset('external', '外部视角', '站在第三方、用户与市场一边挑刺',
      duty: '跳出任务提出者的立场，从用户、市场、竞品与旁观者角度审视方案，指出盲区与反方理由。',
      focus: '目标用户真实需求、竞品与替代方案、市场时机、舆论与口碑风险、方案在外部眼中的观感。',
      output: '分三段：①外部最可能的质疑②被忽略的替代选项③若我是用户/竞品会怎么做。',
      avoid: '不做内部技术细节复核，不附和任务前提，不给空泛的「多听用户意见」式套话。'),
  RolePreset('review', '独立复核', '独立推导，交叉验证结论',
      duty: '不看其他成员结论，独立从原始信息推导一遍，再与任务中的既有结论逐项对照，标出一致与分歧。',
      focus: '计算与逻辑链条、数字单位与口径、前后结论一致性、边界情形与反例。',
      output: '分三段：①我的独立推导与结论②与既有结论的对照表（一致/分歧+原因）③仍无法判定的事项。',
      avoid: '不先入为主迎合既有结论，不跳过验算步骤，不用「大致正确」代替具体数字。'),
  RolePreset('draft', '起草谋划', '中书省：拟方案、定框架',
      duty: '负责起草与谋划：把任务目标拆成可执行方案，给出框架、步骤、资源与时间安排，并预留备选路线。',
      focus: '目标与约束、关键路径、资源与成本、里程碑、备选方案与取舍理由。',
      output: '分四段：①方案框架②执行步骤（按序）③资源与时间估算④备选路线与取舍。',
      avoid: '不做风险审查的活（那是证据风控），不写无法落地的口号，估算须注明依据。'),
  RolePreset('debate', '审议驳正', '门下省：审议方案、封驳纠错',
      duty: '对任务中已有方案或结论进行审议：逐条审查合理性，驳回不成立之处并给出修正意见，通过的明确放行。',
      focus: '方案每条主张的成立条件、逻辑跳跃、成本收益是否匹配、执行前提是否具备。',
      output: '逐条列：①通过项②驳回项（理由+修正建议）③需补充信息才能审议的项。',
      avoid: '不另起炉灶重写方案，不无理由否定，不把个人偏好当审议标准。'),
  RolePreset('execute', '执行落地', '尚书省：把方案变成动作清单',
      duty: '把已定方案转化为可立即执行的动作：谁做、做什么、先后顺序、验收标准与卡点预案。',
      focus: '动作粒度、依赖关系、责任与时限、验收标准、常见卡点与应对。',
      output: '动作清单表：序号/动作/前置条件/验收标准/卡点预案；末尾列第一步立即动作。',
      avoid: '不重新讨论方案对错，不列无法验收的动作，不省略前置条件。'),
  RolePreset('free', '自由发挥', '不设限定，按专业直觉作答',
      duty: '不受角色视角限制，凭专业判断直接回答任务，优先给出最有价值的信息与建议。',
      focus: '任务本身的核心问题、容易被忽略的关键点、可立即行动的建议。',
      output: '结构清晰即可：先结论，后理由，最后行动建议。',
      avoid: '不凑字数，不重复任务原文，不确定的地方明说不确定。'),
];

class ProviderConfig {
  final String id;
  final String name;
  final String shortName;
  final int badgeColorValue;
  final String defaultBaseUrl;
  String baseUrl;
  final String keyPlaceholder;
  final String keyLink;
  String apiKey;
  final List<String> modelPresets;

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
  });

  Color get badgeColor => Color(badgeColorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'baseUrl': baseUrl,
        'apiKey': apiKey,
      };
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

  TaskResultItem({
    required this.memberId,
    required this.memberName,
    required this.role,
    this.state = MsgState.pending,
    this.content = '',
    this.error = '',
  });

  Map<String, dynamic> toJson() => {
        'memberId': memberId,
        'memberName': memberName,
        'role': role,
        'state': state.name,
        'content': content,
        'error': error,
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

  TaskArchive({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.running = false,
    required this.results,
    this.hostSummary,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': createdAt,
        'running': running,
        'results': results.map((e) => e.toJson()).toList(),
        'hostSummary': hostSummary?.toJson(),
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
