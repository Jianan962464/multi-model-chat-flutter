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
  final ValueChanged<ChatMessage>? onQuote;

  /// 单聊（Muse 形式）为 false：气泡不带头像与名字，身份只在顶栏中间。
  /// 群聊为 true：保留头像、名字与主持标识以区分发言者。
  final bool showSender;

  const ChatBubble({
    super.key,
    required this.message,
    this.sender,
    this.onRetry,
    this.onQuote,
    this.showSender = true,
  });

  bool get _quotable =>
      onQuote != null &&
      message.state == MsgState.done &&
      (message.content.trim().isNotEmpty || message.attachments.isNotEmpty);

  void _showMenu(BuildContext context) {
    if (!_quotable) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.format_quote_rounded),
              title: const Text('引用这条消息'),
              onTap: () {
                Navigator.pop(ctx);
                onQuote!(message);
              },
            ),
            if (message.content.trim().isNotEmpty)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('复制原文'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: message.content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已复制原文'), duration: Duration(seconds: 1)),
                  );
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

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
    // Muse 式：浅色大圆角气泡铺底，用户浅蓝灰，成员白/浅灰，主持暖色微染。
    if (isUser) {
      bubbleBg = isDark ? const Color(0xFF2E3A4A) : const Color(0xFFE8EEF7);
    } else if (isErr) {
      bubbleBg = scheme.errorContainer.withValues(alpha: isDark ? 0.55 : 0.7);
    } else if (isHost) {
      bubbleBg = isDark ? const Color(0xFF2A241C) : const Color(0xFFFFF6E8);
      accent = const Color(0xFFD97706);
    } else {
      bubbleBg = isDark ? const Color(0xFF1E1E20) : Colors.white;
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
                    borderRadius: BorderRadius.circular(14),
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
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined,
                          size: 18,
                          color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          a.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: null,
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
                    TextStyle(color: scheme.onSurface, fontSize: 15, height: 1.55),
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
            borderRadius: BorderRadius.circular(14),
          ),
          blockquoteDecoration: BoxDecoration(
            border: Border(left: BorderSide(color: scheme.outlineVariant, width: 3)),
          ),
        ),
      );
    }();

    final quote = message.quote;
    final bubbleChild = (quote == null ||
            message.state == MsgState.pending ||
            message.state == MsgState.error)
        ? contentWidget
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: isDark ? 0.07 : 0.045),
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    left: BorderSide(
                      color: scheme.primary.withValues(alpha: 0.65),
                      width: 3,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      quote.senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      quote.excerpt,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              contentWidget,
            ],
          );

    final col = Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isUser && showSender) ...[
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
        GestureDetector(
          onLongPress: _quotable ? () => _showMenu(context) : null,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * (isUser ? 0.82 : 0.92),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bubbleBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: isDark ? 0.06 : 0.04), width: 0.7),
            ),
            child: bubbleChild,
          ),
        ),
        if (message.state == MsgState.done &&
            (message.content.trim().isNotEmpty || _quotable))
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.content.trim().isNotEmpty)
                  InkWell(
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
                if (_quotable)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onQuote!(message),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.format_quote_rounded, size: 13, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text('引用', style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
              ],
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

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 6 * (1 - t)), child: child),
      ),
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser && showSender && sender != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 22, right: 8),
              child: MemberAvatar(member: sender!, size: 28),
            ),
          ],
          Flexible(child: col),
        ],
      ),
      ),
    );
  }
}

/// 输入框上方引用条：显示被引用者与摘要，可取消。群聊与单聊共用。
class QuoteBar extends StatelessWidget {
  final QuoteRef quote;
  final VoidCallback onCancel;
  const QuoteBar({super.key, required this.quote, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
      decoration: BoxDecoration(
        color: (dark ? Colors.white : Colors.black)
            .withValues(alpha: dark ? 0.07 : 0.045),
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: scheme.primary.withValues(alpha: 0.65), width: 3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '引用 ${quote.senderName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  quote.excerpt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCancel,
            tooltip: '取消引用',
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
