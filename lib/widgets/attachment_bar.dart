import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../models.dart';

const int _kMaxTextChars = 60000;
const int _kMaxAttachments = 6;

String _mimeFor(String name) {
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'bmp':
      return 'image/bmp';
    case 'md':
      return 'text/markdown';
    case 'json':
      return 'application/json';
    case 'csv':
      return 'text/csv';
    default:
      return 'text/plain';
  }
}

bool _isImageName(String name) =>
    RegExp(r'\.(jpg|jpeg|png|webp|gif|bmp)$', caseSensitive: false)
        .hasMatch(name);

/// 附件选择：拍照 / 相册图片 / 文件（图片或文本）。
/// 返回选中的附件列表（取消返回空）。错误通过 SnackBar 提示，不抛异常。
Future<List<ChatAttachment>> pickAttachments(BuildContext context) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: Color(0xFF007AFF)),
            title: const Text('拍照'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF34C759)),
            title: const Text('从相册选图片'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.attach_file_rounded, color: Color(0xFFFF9500)),
            title: const Text('选择文件（图片或文本）'),
            subtitle: const Text('文本文件内容会附带发送，图片按多模态发送'),
            onTap: () => Navigator.pop(ctx, 'file'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return const [];

  void toast(String msg) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  try {
    // 文件选择走原生 SAF 通道（MainActivity 实现），避免第三方插件兼容问题。
    const channel = MethodChannel('mmchat/files');
    final picked = await channel.invokeListMethod<dynamic>(
        choice == 'camera'
            ? 'pickCamera'
            : (choice == 'gallery' ? 'pickImages' : 'pickFiles'));
    if (picked == null) return const [];
    final out = <ChatAttachment>[];
    for (final item in picked.take(_kMaxAttachments)) {
      if (item is! Map) continue;
      final name = item['name']?.toString() ?? '附件';
      final b64 = item['base64']?.toString() ?? '';
      if (b64.isEmpty) continue;
      final bytes = base64Decode(b64);
      if (_isImageName(name)) {
        if (bytes.length > 8 * 1024 * 1024) {
          toast('$name 太大（>8MB），已跳过，请先压缩');
          continue;
        }
        out.add(ChatAttachment(
          name: name,
          mime: _mimeFor(name),
          isImage: true,
          dataBase64: b64,
        ));
      } else {
        if (bytes.contains(0)) {
          toast('$name 不是文本文件，已跳过');
          continue;
        }
        var text = utf8.decode(bytes, allowMalformed: true);
        var truncated = false;
        if (text.length > _kMaxTextChars) {
          text = text.substring(0, _kMaxTextChars);
          truncated = true;
        }
        if (truncated) toast('$name 过长，已截断后发送');
        out.add(ChatAttachment(
          name: name,
          mime: _mimeFor(name),
          isImage: false,
          textContent: truncated ? '$text\n…（文件过长，已截断）' : text,
        ));
      }
    }
    return out;
  } on PlatformException catch (e) {
    toast(e.message ?? '选择附件失败，请重试');
    return const [];
  } catch (_) {
    toast('选择附件失败，请重试');
    return const [];
  }
}

/// 输入框上方待发送附件预览行。
class PendingAttachmentsRow extends StatelessWidget {
  final List<ChatAttachment> attachments;
  final void Function(int index) onRemove;

  const PendingAttachmentsRow({
    super.key,
    required this.attachments,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 8),
        itemCount: attachments.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final a = attachments[i];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: a.isImage ? 56 : 120,
                height: 56,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: a.isImage
                    ? Image.memory(
                        base64Decode(a.dataBase64),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image_outlined),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            Icon(Icons.description_outlined,
                                size: 18, color: scheme.onSurfaceVariant),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                a.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              Positioned(
                right: -6,
                top: -6,
                child: InkWell(
                  onTap: () => onRemove(i),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: scheme.error,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded,
                        size: 14, color: scheme.onError),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 附件按钮（输入框左侧）。
class AttachButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AttachButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: '添加附件（图片/文件）',
      iconSize: 22,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      icon: const Icon(Icons.add_circle_outline_rounded),
    );
  }
}
