import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('拍照'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('从相册选图片'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.attach_file_rounded),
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
    if (choice == 'camera' || choice == 'gallery') {
      final picker = ImagePicker();
      final files = choice == 'camera'
          ? [
              await picker.pickImage(
                source: ImageSource.camera,
                maxWidth: 1280,
                maxHeight: 1280,
                imageQuality: 80,
              )
            ].whereType<XFile>().toList()
          : await picker.pickMultiImage(
              maxWidth: 1280,
              maxHeight: 1280,
              imageQuality: 80,
              limit: _kMaxAttachments,
            );
      final out = <ChatAttachment>[];
      for (final f in files.take(_kMaxAttachments)) {
        final bytes = await f.readAsBytes();
        out.add(ChatAttachment(
          name: f.name,
          mime: f.mimeType ?? _mimeFor(f.name),
          isImage: true,
          dataBase64: base64Encode(bytes),
        ));
      }
      return out;
    }

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const [
        'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp',
        'txt', 'md', 'json', 'csv', 'log', 'xml', 'yaml', 'yml',
        'dart', 'py', 'js', 'ts', 'java', 'kt', 'c', 'cpp', 'h',
        'html', 'css', 'sh', 'ini', 'toml',
      ],
    );
    if (result == null) return const [];
    final out = <ChatAttachment>[];
    for (final f in result.files.take(_kMaxAttachments)) {
      final bytes = f.bytes ??
          (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) continue;
      if (_isImageName(f.name)) {
        if (bytes.length > 8 * 1024 * 1024) {
          toast('${f.name} 太大（>8MB），已跳过，请先压缩');
          continue;
        }
        out.add(ChatAttachment(
          name: f.name,
          mime: _mimeFor(f.name),
          isImage: true,
          dataBase64: base64Encode(bytes),
        ));
      } else {
        var text = utf8.decode(bytes, allowMalformed: true);
        var truncated = false;
        if (text.length > _kMaxTextChars) {
          text = text.substring(0, _kMaxTextChars);
          truncated = true;
        }
        out.add(ChatAttachment(
          name: f.name,
          mime: _mimeFor(f.name),
          isImage: false,
          textContent: truncated ? '$text\n…（文件过长，已截断）' : text,
        ));
      }
    }
    return out;
  } catch (e) {
    toast('选择附件失败：$e');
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
                  borderRadius: BorderRadius.circular(12),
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
