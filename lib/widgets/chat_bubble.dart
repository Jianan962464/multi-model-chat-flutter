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
    final bg = Theme.of(context).colorScheme.surface;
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
              color: member.color,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              member.shortText,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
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
    final isDark = theme.brightness == Brightness.dark;
    final isUser = message.role == 'user';
    final isHost = message.senderId == 'host';
    final isErr = message.state == MsgState.error;

    Color bubbleBg = theme.colorScheme.surface;
    Color borderCol = theme.dividerColor.withValues(alpha: 0.35);
    if (isUser) {
      bubbleBg = const Color(0xFF2563EB);
      borderCol = Colors.transparent;
    } else if (isHost) {
      bubbleBg = isDark ? const Color(0xFF252014) : const Color(0xFFFFF8E8);
      borderCol = isDark ? const Color(0xFF6B521F) : const Color(0xFFF5D487);
    } else if (isErr) {
      bubbleBg = isDark ? const Color(0xFF2C1719) : const Color(0xFFFEF2F2);
      borderCol = const Color(0xFFDC2626);
    }

    final contentWidget = () {
      if (message.state == MsgState.pending) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Text('正在输入…', style: TextStyle(fontSize: 13.5)),
            ],
          ),
        );
      }
      if (message.state == MsgState.error) {
        return Text(
          message.error.isNotEmpty ? message.error : '调用失败',
          style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13.5),
        );
      }
      if (isUser) {
        return SelectableText(
          message.content,
          style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.5),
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
        ),
      );
    }();

    final col = Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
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
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              if (isHost) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '主持',
                    style: TextStyle(
                      color: Colors.white,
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
              style: TextStyle(
                fontSize: 11,
                color: theme.hintColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleBg,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(isUser ? 14 : 4),
              topRight: Radius.circular(isUser ? 4 : 14),
              bottomLeft: const Radius.circular(14),
              bottomRight: const Radius.circular(14),
            ),
            border: Border.all(color: borderCol),
          ),
          child: contentWidget,
        ),
        if (message.state == MsgState.done)
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 34),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message.content));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('已复制原文'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 14),
            label: const Text('复制', style: TextStyle(fontSize: 12)),
          ),
        if (isErr && onRetry != null)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              minimumSize: const Size(44, 36),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('重试', style: TextStyle(fontSize: 12.5)),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser && sender != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 18, right: 8),
              child: MemberAvatar(member: sender!, size: 28),
            ),
          ],
          Flexible(child: col),
        ],
      ),
    );
  }
}
