import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/attachment_bar.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';

/// 单独对话视图（可嵌入首页主区，由侧边栏切换）。
class DmView extends StatefulWidget {
  final AppController controller;
  final String memberId;

  const DmView({super.key, required this.controller, required this.memberId});

  @override
  State<DmView> createState() => _DmViewState();
}

class _DmViewState extends State<DmView> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatAttachment> _pending = [];
  QuoteRef? _quote;
  final FocusNode _inputFocus = FocusNode();

  @override
  void didUpdateWidget(DmView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.memberId != widget.memberId) {
      _quote = null;
      _pending = [];
      _inputController.clear();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _attach() async {
    final picked = await pickAttachments(context);
    if (picked.isEmpty || !mounted) return;
    setState(() => _pending = [..._pending, ...picked].take(6).toList());
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty && _pending.isEmpty) return;
    final attachments = _pending;
    final quote = _quote;
    _inputController.clear();
    setState(() {
      _pending = [];
      _quote = null;
    });
    _scrollToBottom();
    await widget.controller.sendDmMessage(widget.memberId, text,
        attachments: attachments, quote: quote);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final member = c.getEntity(widget.memberId);
    if (member == null) {
      return const Center(child: Text('成员不存在或已被删除'));
    }
    final status = c.getEntityStatus(member.id);
    final list = c.getDmList(member.id);
    final theme = Theme.of(context);

    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF111113), Color(0xFF17171A)]
              : const [Color(0xFFFAFAF8), Color(0xFFF3F4F2)],
        ),
      ),
      child: Column(
      children: [
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MemberAvatar(member: member, status: status, size: 56),
                        const SizedBox(height: 14),
                        Text(member.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          '与 ${member.name} 的独立单聊，记录与群聊分开保存。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final msg = list[i];
                    return ChatBubble(
                      message: msg,
                      showSender: false,
                      sender: msg.role == 'user' ? null : member,
                      onRetry: () => c.retryDmMessage(member.id, msg.id),
                      onQuote: (m) {
                        setState(() => _quote = QuoteRef.fromMessage(m));
                        _inputFocus.requestFocus();
                      },
                    );
                  },
                ),
        ),
        ComposerShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_quote != null)
                QuoteBar(
                  quote: _quote!,
                  onCancel: () => setState(() => _quote = null),
                ),
              PendingAttachmentsRow(
                attachments: _pending,
                onRemove: (i) => setState(() => _pending.removeAt(i)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AttachButton(onPressed: _attach),
                  Expanded(
                child: TextField(
                  controller: _inputController,
                  focusNode: _inputFocus,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: '发消息单独对话…',
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                  ),
                ),
              ),
                  const SizedBox(width: 6),
                  SendButton(onPressed: _send),
                ],
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

/// 独立页面版单聊（保留兼容入口）。
class DmScreen extends StatelessWidget {
  final AppController controller;
  final String memberId;

  const DmScreen({super.key, required this.controller, required this.memberId});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final member = controller.getEntity(memberId);
        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            toolbarHeight: 76,
            title: member == null
                ? const Text('单独对话')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MemberAvatar(
                          member: member,
                          status: controller.getEntityStatus(member.id),
                          size: 40),
                      const SizedBox(height: 3),
                      Text(member.name,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
          ),
          body: SafeArea(
            top: false,
            child: DmView(controller: controller, memberId: memberId),
          ),
        );
      },
    );
  }
}
