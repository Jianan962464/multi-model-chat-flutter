import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const Duration defaultTimeout = Duration(seconds: 60);

  static String _cleanBase(String baseUrl) {
    final b = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(b);
    if (b.isEmpty || uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      throw ApiException('接口地址不正确，请在设置填写完整的 https://…/v1 地址');
    }
    return b;
  }

  static String _humanNetError(Object e) {
    if (e is SocketException) return '网络连不上，请检查网络或接口地址后重试';
    if (e is HandshakeException) return '接口证书校验失败，请检查接口地址是否正确';
    if (e is http.ClientException) return '网络请求失败，请检查网络后重试';
    if (e is FormatException) return '接口返回了无法解析的内容，请确认接口地址填对';
    return '请求失败，请稍后重试';
  }

  static Future<List<String>> fetchModels({
    required String baseUrl,
    required String apiKey,
    required String providerId,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty && providerId != 'openrouter') {
      throw ApiException('请先填写并保存 Key 再拉取模型列表');
    }

    final cleanBase = _cleanBase(baseUrl);
    final uri = Uri.parse('$cleanBase/models');

    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (key.isNotEmpty) {
      headers['Authorization'] = 'Bearer $key';
    }
    if (providerId == 'openrouter') {
      headers['HTTP-Referer'] = 'https://github.com/multi-model-chat-flutter';
      headers['X-Title'] = 'Multi-Model Group Chat Flutter';
    }

    try {
      final res = await http.get(uri, headers: headers).timeout(timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        String detail = '';
        try {
          final errMap = jsonDecode(utf8.decode(res.bodyBytes));
          if (errMap is Map) {
            final e = errMap['error'];
            if (e is Map && e['message'] is String) {
              detail = e['message'] as String;
            } else if (errMap['message'] is String) {
              detail = errMap['message'] as String;
            }
          }
        } catch (_) {}
        if (res.statusCode == 401 || res.statusCode == 403) {
          throw ApiException('Key 无效或无权限（HTTP ${res.statusCode}）${detail.isNotEmpty ? '：$detail' : ''}');
        }
        throw ApiException('拉取失败（HTTP ${res.statusCode}）${detail.isNotEmpty ? '：$detail' : ''}');
      }

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      // 各供应商 /models 形状不一：data/models/items/results 列表、
      // 顶层列表、data 为 {模型ID: {...}} 映射、条目用 id/name/model 等字段。
      final rawItems = <dynamic>[];
      void collect(dynamic node) {
        if (node is List) {
          rawItems.addAll(node);
        } else if (node is Map) {
          var found = false;
          for (final k in ['data', 'models', 'items', 'results', 'list']) {
            if (node[k] is List || node[k] is Map) {
              collect(node[k]);
              found = true;
            }
          }
          if (!found) {
            // {模型ID: {...}, ...} 映射形状
            for (final e in node.entries) {
              if (e.value is Map && e.key is String) {
                rawItems.add({'id': e.key, ...(e.value as Map)});
              }
            }
          }
        }
      }

      collect(decoded);
      if (rawItems.isEmpty) {
        throw ApiException('返回格式不支持，未能解析模型列表');
      }

      String? idOf(Map item) {
        for (final k in ['id', 'model', 'model_id', 'modelId', 'name', 'slug']) {
          final v = item[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
          if (v is Map) {
            final nested = idOf(v);
            if (nested != null) return nested;
          }
        }
        return null;
      }

      final ids = <String>{};
      for (final item in rawItems) {
        if (item is Map) {
          final id = idOf(item);
          if (id == null) continue;
          if (providerId == 'openrouter') {
            final pricing = item['pricing'];
            double priceOf(String k) {
              if (pricing is Map) {
                final v = pricing[k];
                if (v is num) return v.toDouble();
                if (v is String) return double.tryParse(v) ?? -1;
              }
              return -1;
            }

            final isFree = id == 'openrouter/free' ||
                id.endsWith(':free') ||
                (priceOf('prompt') == 0 && priceOf('completion') == 0);
            if (!isFree) continue;
            final arch = item['architecture'];
            if (arch is Map) {
              final outs = arch['output_modalities'];
              if (outs is List &&
                  (!outs.contains('text') || outs.contains('audio'))) {
                continue;
              }
            }
          }
          ids.add(id);
        } else if (item is String && item.trim().isNotEmpty) {
          ids.add(item.trim());
        }
      }
      if (providerId == 'openrouter') ids.add('openrouter/free');

      if (ids.isEmpty) {
        throw ApiException('接口未返回任何可用模型');
      }

      final sorted = ids.toList()
        ..sort((a, b) {
          if (a == 'openrouter/free') return -1;
          if (b == 'openrouter/free') return 1;
          return a.toLowerCase().compareTo(b.toLowerCase());
        });
      return sorted;
    } on TimeoutException {
      throw ApiException('拉取模型列表超时，请重试');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_humanNetError(e));
    }
  }

  static Future<String> chatCompletion({
    required String baseUrl,
    required String apiKey,
    required String model,
    required String providerId,
    required List<Map<String, dynamic>> messages,
    Duration timeout = defaultTimeout,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw ApiException('未填 Key，请前往设置填写');
    }

    if (model.trim().isEmpty) {
      throw ApiException('未填模型 ID，请前往设置选择模型');
    }
    final cleanBase = _cleanBase(baseUrl);
    final uri = Uri.parse('$cleanBase/chat/completions');

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $key',
    };
    if (providerId == 'openrouter') {
      headers['HTTP-Referer'] = 'https://github.com/multi-model-chat-flutter';
      headers['X-Title'] = 'Multi-Model Group Chat Flutter';
    }

    final body = jsonEncode({
      'model': model,
      'messages': messages,
      'temperature': 0.7,
    });

    try {
      final res = await http
          .post(uri, headers: headers, body: body)
          .timeout(timeout);

      if (res.statusCode < 200 || res.statusCode >= 300) {
        String detail = '';
        try {
          final errMap = jsonDecode(utf8.decode(res.bodyBytes));
          if (errMap is Map) {
            final e = errMap['error'];
            if (e is Map && e['message'] is String) {
              detail = e['message'] as String;
            } else if (errMap['message'] is String) {
              detail = errMap['message'] as String;
            }
          }
        } catch (_) {}

        if (res.statusCode == 401 || res.statusCode == 403) {
          throw ApiException('Key 无效或无权限（HTTP ${res.statusCode}）${detail.isNotEmpty ? '：$detail' : ''}');
        }
        if (res.statusCode == 402) {
          throw ApiException('该模型需付费/余额不足（HTTP 402），请在设置改选免费模型（如 openrouter/free）${detail.isNotEmpty ? '：$detail' : ''}');
        }
        if (res.statusCode == 404) {
          throw ApiException('模型不存在或已下线（HTTP 404）：$model，请在设置重新选择${detail.isNotEmpty ? '：$detail' : ''}');
        }
        final lowerDetail = detail.toLowerCase();
        final sentImage = messages.any((m) =>
            m['content'] is List &&
            (m['content'] as List).any((p) =>
                p is Map && p['type'] == 'image_url'));
        if (sentImage &&
            (res.statusCode == 400 || res.statusCode == 415 || res.statusCode == 422) &&
            (lowerDetail.contains('image') ||
                lowerDetail.contains('vision') ||
                lowerDetail.contains('multimodal') ||
                lowerDetail.contains('modalit'))) {
          throw ApiException(
              '该模型不支持图片输入（HTTP ${res.statusCode}），请换多模态模型或去掉图片再发${detail.isNotEmpty ? '：$detail' : ''}');
        }
        if (res.statusCode == 429) {
          throw ApiException('限流 / 额度不足（HTTP 429）${detail.isNotEmpty ? '：$detail' : ''}');
        }
        throw ApiException('接口报错（HTTP ${res.statusCode}）${detail.isNotEmpty ? '：$detail' : ''}');
      }

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final choices = data is Map ? data['choices'] : null;
      final first = (choices is List && choices.isNotEmpty) ? choices.first : null;
      final msg = first is Map ? first['message'] : null;
      final rawContent = msg is Map ? msg['content'] : null;
      String content = '';
      if (rawContent is String) {
        content = rawContent;
      } else if (rawContent is List) {
        // 部分供应商把回复拆成内容片段列表
        content = rawContent
            .whereType<Map>()
            .map((part) => part['text']?.toString() ?? '')
            .join();
      }
      if (content.trim().isEmpty) {
        throw ApiException('空回复，请点击重试');
      }
      return content.trim();
    } on TimeoutException {
      throw ApiException('请求超时（${timeout.inSeconds}s），请点击重试');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_humanNetError(e));
    }
  }
}
