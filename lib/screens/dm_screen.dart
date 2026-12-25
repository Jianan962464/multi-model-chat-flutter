import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/ui_bits.dart';

class DmScreen extends StatefulWidget {
  final AppController controller;
  final String memberId;

  const DmScreen({
    super.key,
    required this.controller,
    required this.memberId,
  });

  @override
  State<DmScreen> createState() => _DmScreenState();
}

class _DmScreenState extends State<DmScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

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

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    _scrollToBottom();
    await widget.controller.sendDmMessage(widget.memberId, text);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final member = c.getEntity(widget.memberId);
        if (member == null) {
          return const Scaffold(body: Center(child: Text('成员不存在')));
        }
        final status = c.getEntityStatus(member.id);
        final list = c.getDmList(member.id);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                MemberAvatar(member: member, status: status, size: 32),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, style: const TextStyle(fontSize: 16)),
                    Text(
                      status.label,
                      style: TextStyle(fontSize: 12, color: theme.hintColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: SafeArea(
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
                                Text(member.name,
                                    style: theme.textTheme.titleMedium),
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
                              sender: msg.role == 'user' ? null : member,
                              onRetry: () =>
                                  c.retryDmMessage(member.id, msg.id),
                            );
                          },
                        ),
                ),
                ComposerShell(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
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
                            contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SendButton(onPressed: _send),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
