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
  const RolePreset(this.id, this.name, this.desc);
}

const List<RolePreset> kRolePresets = [
  RolePreset('evidence', '证据风控', '只查证据来源、假设漏洞与潜在风险'),
  RolePreset('external', '外部视角', '从第三方、用户或市场角度提出不同声音'),
  RolePreset('review', '独立复核', '独立推导并交叉验证结论与逻辑一致性'),
  RolePreset('free', '自由发挥', '不设限定视角，按专业直觉直接作答'),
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
