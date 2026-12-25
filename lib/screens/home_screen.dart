import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models.dart';
import '../widgets/chat_bubble.dart';
import 'chat_view.dart';
import 'dm_screen.dart';
import 'office_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;

  void _openDm(MemberConfig member) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DmScreen(controller: widget.controller, memberId: member.id),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final headerMembers = [c.host, ...c.enabledMembers];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: theme.colorScheme.surface,
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: headerMembers.map((m) {
                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _openDm(m),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 4),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      MemberAvatar(
                                        member: m,
                                        status: c.getEntityStatus(m.id),
                                        size: 36,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        m.name,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme.textTheme.bodySmall?.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _openSettings,
                        tooltip: '设置',
                        iconSize: 22,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _TabPill(
                          label: '群聊',
                          active: _tabIndex == 0,
                          onTap: () => setState(() => _tabIndex = 0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TabPill(
                          label: '办公室 · 派活',
                          active: _tabIndex == 1,
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  GroupChatView(controller: c),
                  OfficeScreen(controller: c, onOpenDm: _openDm),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? theme.colorScheme.surfaceContainerHighest
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? theme.colorScheme.onSurface
                : theme.textTheme.bodySmall?.color,
          ),
        ),
      ),
    );
  }
}
