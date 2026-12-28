import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/attachment_bar.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';

class GroupChatView extends StatefulWidget {
  final AppController controller;
  const GroupChatView({super.key, required this.controller});

  @override
  State<GroupChatView> createState() => _GroupChatViewState();
}

class _GroupChatViewState extends State<GroupChatView> {
  static const int _pageStep = 60;
  int _visibleCount = _pageStep;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  int _lastMsgCount = 0;
  List<ChatAttachment> _pending = [];
  QuoteRef? _quote;
  final FocusNode _inputFocus = FocusNode();

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;
    final pos = _scrollController.position;
    return pos.maxScrollExtent - pos.pixels <= 80;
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

  void _insertMention(String name) {
    final cur = _inputController.text;
    final tag = '@$name ';
    if (!cur.contains('@$name')) {
      _inputController.text = '$tag$cur';
      _inputController.selection = TextSelection.fromPosition(
        TextPosition(offset: _inputController.text.length),
      );
    }
  }

  Future<void> _attach() async {
    final picked = await pickAttachments(context);
    if (picked.isEmpty || !mounted) return;
    setState(() => _pending = [..._pending, ...picked].take(6).toList());
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty && _pending.isEmpty) return;
    if (widget.controller.groupMembers().isEmpty &&
        !text.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('暂无启用成员，先去设置启用或添加成员')));
      return;
    }
    final attachments = _pending;
    final quote = _quote;
    _inputController.clear();
    setState(() {
      _pending = [];
      _quote = null;
    });
    await widget.controller
        .sendGroupMessage(text, attachments: attachments, quote: quote);
    if (_isNearBottom()) _scrollToBottom();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final all = c.groupMsgs;

    if (all.length > _lastMsgCount && _isNearBottom()) {
      _scrollToBottom();
    }
    _lastMsgCount = all.length;

    final start = (all.length - _visibleCount).clamp(0, all.length);
    final slice = all.sublist(start);
    final mentionList = [c.host, ...c.groupMembers()];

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
          child: all.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark ? const Color(0xFF242426) : Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.auto_awesome_outlined,
                              size: 30, color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '有什么想问大家的？',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.3),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '发一条消息，启用成员并行回复，奈雪主持汇总。侧边栏可切换单聊与派活。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: theme.hintColor,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: slice.length + (start > 0 ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (start > 0 && index == 0) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _visibleCount += _pageStep),
                            child: Text('加载更早消息（还有 $start 条）'),
                          ),
                        ),
                      );
                    }
                    final msg = slice[start > 0 ? index - 1 : index];
                    return ChatBubble(
                      message: msg,
                      sender: msg.role == 'user' ? null : c.getEntity(msg.senderId),
                      onRetry: () => c.retryGroupMessage(msg.id),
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
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: mentionList.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final m = mentionList[i];
                    return IosChip(
                      label: '@${m.name}',
                      dotColor: m.color,
                      onTap: () => _insertMention(m.name),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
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
                        hintText: '发消息给全体成员，或点上方 @ 单叫一位…',
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 11),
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
