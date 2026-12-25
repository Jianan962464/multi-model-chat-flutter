import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';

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
                          child: Text(
                            '与 ${member.name} 的独立单聊，记录与群聊分开保存。',
                            style: TextStyle(color: theme.hintColor),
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
                Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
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
                          decoration: InputDecoration(
                            hintText: '发消息单独对话…',
                            isDense: true,
                            filled: true,
                            fillColor: theme.scaffoldBackgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: FilledButton(
                          onPressed: _send,
                          child: const Text('发送'),
                        ),
                      ),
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
