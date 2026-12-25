import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';

class MemberAvatar extends StatelessWidget {
  final MemberConfig member;
  final MemberStatus? status;
  final double size;

  const MemberAvatar({
    super.key,
    required this.member,
    this.status,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final c = member.color;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(c, Colors.white, 0.18)!,
                  Color.lerp(c, Colors.black, 0.14)!,
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              member.shortText,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: size * 0.34,
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (status != null)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: status!.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: bg, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final MemberConfig? sender;
  final VoidCallback? onRetry;

  const ChatBubble({
    super.key,
    required this.message,
    this.sender,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isUser = message.role == 'user';
    final isHost = message.senderId == 'host';
    final isErr = message.state == MsgState.error;

    Color bubbleBg;
    Color? accent;
    if (isUser) {
      bubbleBg = scheme.primary;
    } else if (isErr) {
      bubbleBg = scheme.errorContainer.withValues(alpha: isDark ? 0.55 : 0.7);
    } else if (isHost) {
      bubbleBg = isDark ? const Color(0xFF2A2113) : const Color(0xFFFFF4DE);
      accent = const Color(0xFFD97706);
    } else {
      bubbleBg = isDark ? const Color(0xFF1B2029) : Colors.white;
      accent = sender?.color;
    }

    Widget attachmentsWidget() {
      if (message.attachments.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(
            bottom: message.content.trim().isEmpty ? 0 : 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in message.attachments)
              if (a.isImage)
                InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => Dialog(
                      insetPadding: const EdgeInsets.all(16),
                      child: InteractiveViewer(
                        child: Image.memory(base64Decode(a.dataBase64),
                            fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      base64Decode(a.dataBase64),
                      width: 180,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        width: 120,
                        height: 80,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: (isUser
                            ? scheme.onPrimary
                            : scheme.surfaceContainerLow)
                        .withValues(alpha: isUser ? 0.18 : 1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined,
                          size: 18,
                          color: isUser
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          a.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isUser ? scheme.onPrimary : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      );
    }

    final contentWidget = () {
      if (message.state == MsgState.pending) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Text('正在输入…',
                  style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant)),
            ],
          ),
        );
      }
      if (message.state == MsgState.error) {
        return Text(
          message.error.isNotEmpty ? message.error : '调用失败',
          style: TextStyle(color: scheme.onErrorContainer, fontSize: 13.5, height: 1.5),
        );
      }
      if (isUser) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            attachmentsWidget(),
            if (message.content.trim().isNotEmpty)
              SelectableText(
                message.content,
                style:
                    TextStyle(color: scheme.onPrimary, fontSize: 14.5, height: 1.5),
              ),
          ],
        );
      }
      return MarkdownBody(
        data: message.content,
        selectable: true,
        onTapLink: (text, href, title) {
          if (href == null) return;
          final uri = Uri.tryParse(href);
          if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'mailto')) {
            launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
          p: theme.textTheme.bodyMedium?.copyWith(fontSize: 14.5, height: 1.55),
          a: TextStyle(color: scheme.primary),
          code: TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            backgroundColor: scheme.surfaceContainerLow,
          ),
          codeblockDecoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          blockquoteDecoration: BoxDecoration(
            border: Border(left: BorderSide(color: scheme.outlineVariant, width: 3)),
          ),
        ),
      );
    }();

    const rBig = Radius.circular(20);
    const rSmall = Radius.circular(6);
    final col = Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isUser) ...[
              Text(
                message.senderName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accent ?? scheme.onSurfaceVariant,
                ),
              ),
              if (isHost) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '主持',
                    style: TextStyle(
                      color: Color(0xFFB45309),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
            ],
            Text(
              AppHelpers.formatTime(message.ts),
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.80,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleBg,
            borderRadius: BorderRadius.only(
              topLeft: isUser ? rBig : rSmall,
              topRight: isUser ? rSmall : rBig,
              bottomLeft: rBig,
              bottomRight: rBig,
            ),
            border: (!isUser && !isErr)
                ? Border.all(
                    color: scheme.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.55),
                    width: 0.7,
                  )
                : null,
          ),
          child: contentWidget,
        ),
        if (message.state == MsgState.done)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已复制原文'), duration: Duration(seconds: 1)),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.copy_rounded, size: 13, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('复制', style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          ),
        if (isErr && onRetry != null)
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('重试', style: TextStyle(fontSize: 12.5)),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 14),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser && sender != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, right: 8),
              child: MemberAvatar(member: sender!, size: 28),
            ),
          ],
          Flexible(child: col),
        ],
      ),
    );
  }
}
