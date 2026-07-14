import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/ai_repository.dart';

const _blue = Color(0xFF315CFF);
const _violet = Color(0xFF8A4DFF);

class AiAssistantPage extends ConsumerStatefulWidget {
  const AiAssistantPage({super.key});

  @override
  ConsumerState<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends ConsumerState<AiAssistantPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <_ChatMessage>[
    const _ChatMessage(
      role: 'assistant',
      text: 'Siap! Kamu juga bisa mengetik permintaan bebas di bawah ini.',
    ),
  ];
  bool _sending = false;

  static const _suggestions = [
    _Suggestion(
      icon: Icons.directions_car_outlined,
      label: 'STNK saya habis bulan depan',
      color: _violet,
    ),
    _Suggestion(
      icon: Icons.badge_outlined,
      label: 'Catat paspor saya sampai 12 Juni 2027',
      color: _blue,
    ),
    _Suggestion(
      icon: Icons.subscriptions_outlined,
      label: 'Ingatkan tagihan Netflix tiap bulan',
      color: Color(0xFFE11D48),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                children: [
                  _Header(onRefresh: _resetChat),
                  const SizedBox(height: 16),
                  const _AssistantIntro(),
                  const SizedBox(height: 14),
                  const _QuickActions(),
                  const SizedBox(height: 16),
                  _SuggestionSection(
                    suggestions: _suggestions,
                    onSelected: (message) => _sendText(message),
                  ),
                  const SizedBox(height: 12),
                  for (final message in _messages) _Bubble(message: message),
                  if (_sending)
                    const _Bubble(
                      message: _ChatMessage(
                        role: 'assistant',
                        text: 'Sebentar, saya susun jawabannya...',
                      ),
                      loading: true,
                    ),
                ],
              ),
            ),
            _Composer(
              controller: _controller,
              sending: _sending,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }

  void _resetChat() {
    setState(() {
      _controller.clear();
      _messages
        ..clear()
        ..add(
          const _ChatMessage(
            role: 'assistant',
            text:
                'Siap! Kamu juga bisa mengetik permintaan bebas di bawah ini.',
          ),
        );
    });
  }

  Future<void> _send() async {
    await _sendText(_controller.text);
  }

  Future<void> _sendText(String rawMessage) async {
    final token = ref.read(authControllerProvider).token;
    final message = rawMessage.trim();
    if (token == null || message.isEmpty || _sending) {
      return;
    }

    setState(() {
      _messages.add(_ChatMessage(role: 'user', text: message));
      _controller.clear();
      _sending = true;
    });
    _scrollToBottom();

    try {
      final reply = await ref.read(aiRepositoryProvider).chat(token, message);
      if (!mounted) {
        return;
      }
      setState(
        () => _messages.add(_ChatMessage(role: 'assistant', text: reply)),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(
        () => _messages.add(
          const _ChatMessage(
            role: 'assistant',
            text: 'Maaf, AI belum bisa merespons. Coba lagi sebentar ya.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Assistant',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: 36,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Bantu susun dokumen, reminder, dan langganan dengan cepat.',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  height: 1.42,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        _CircleAction(
          tooltip: 'Reset chat',
          icon: Icons.refresh_rounded,
          onPressed: onRefresh,
        ),
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.shadow.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.onSurface,
              size: 27,
            ),
          ),
        ),
      ),
    );
  }
}

class _AssistantIntro extends StatelessWidget {
  const _AssistantIntro();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final avatarSize = constraints.maxWidth < 360 ? 58.0 : 66.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: -30,
              right: -22,
              child: Icon(
                Icons.auto_awesome,
                color: _violet.withValues(alpha: 0.25),
                size: 28,
              ),
            ),
            Positioned(
              top: 12,
              right: 38,
              child: Icon(
                Icons.auto_awesome,
                color: _blue.withValues(alpha: 0.16),
                size: 18,
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _RobotAvatar(size: avatarSize),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).colorScheme.shadow.withValues(alpha: 0.10),
                          blurRadius: 30,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _violet.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'AI Assistant',
                            style: TextStyle(
                              color: _violet,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Halo! Saya bisa bantu membuat reminder, mencatat dokumen penting, atau mengelola langganan digital kamu.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontSize: 14.5,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                                height: 1.34,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _RobotAvatar extends StatelessWidget {
  const _RobotAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.64,
          height: size * 0.54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF182345), Color(0xFF315CFF)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: -12,
                child: Container(
                  width: 6,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Eye(size: size * 0.08),
                  SizedBox(width: size * 0.13),
                  _Eye(size: size * 0.08),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Eye extends StatelessWidget {
  const _Eye({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF67F0FF),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  static const _items = [
    _QuickAction(
      icon: Icons.notifications_active_outlined,
      label: 'Tambah\nreminder',
      color: _violet,
    ),
    _QuickAction(
      icon: Icons.inventory_2_outlined,
      label: 'Catat\ndokumen',
      color: _blue,
    ),
    _QuickAction(
      icon: Icons.credit_card_rounded,
      label: 'Langganan\ndigital',
      color: Color(0xFF0E9F6E),
    ),
    _QuickAction(
      icon: Icons.event_busy_outlined,
      label: 'Cek jatuh\ntempo',
      color: Color(0xFFE11D48),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < _items.length; index++) ...[
          Expanded(child: _QuickActionCard(item: _items[index])),
          if (index != _items.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _QuickAction {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.item});

  final _QuickAction item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const Spacer(),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 10.5,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionSection extends StatelessWidget {
  const _SuggestionSection({
    required this.suggestions,
    required this.onSelected,
  });

  final List<_Suggestion> suggestions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Coba tanya AI',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                'Lihat semua',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(
                  context,
                ).colorScheme.shadow.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var index = 0; index < suggestions.length; index++)
                _SuggestionTile(
                  suggestion: suggestions[index],
                  showDivider: index != suggestions.length - 1,
                  onTap: () => onSelected(suggestions[index].label),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Suggestion {
  const _Suggestion({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.showDivider,
    required this.onTap,
  });

  final _Suggestion suggestion;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: suggestion.color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(suggestion.icon, color: suggestion.color),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      suggestion.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
            if (showDivider)
              Divider(
                height: 1,
                indent: 76,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).scaffoldBackgroundColor,
            blurRadius: 18,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 18, right: 8),
                    child: Icon(Icons.auto_awesome, color: _violet),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 1,
                      textInputAction: TextInputAction.send,
                      style: const TextStyle(fontSize: 15),
                      onSubmitted: (_) => sending ? null : onSend(),
                      decoration: const InputDecoration(
                        hintText: 'Contoh: STNK saya habis bulan depan',
                        hintStyle: TextStyle(fontSize: 13.5),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 52,
            height: 52,
            child: IconButton.filled(
              tooltip: 'Kirim',
              onPressed: sending ? null : onSend,
              style: IconButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _blue.withValues(alpha: 0.42),
              ),
              icon: sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 31),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.role, required this.text});

  final String role;
  final String text;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.loading = false});

  final _ChatMessage message;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[const _MiniRobot(), const SizedBox(width: 10)],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isUser)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 6),
                    child: Text(
                      'AI',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                Container(
                  constraints: const BoxConstraints(maxWidth: 330),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(colors: [_blue, _violet])
                        : LinearGradient(
                            colors: [
                              Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                              Theme.of(context).colorScheme.surface,
                            ],
                          ),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(22),
                      topRight: const Radius.circular(22),
                      bottomLeft: Radius.circular(isUser ? 22 : 8),
                      bottomRight: Radius.circular(isUser ? 8 : 22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(
                          context,
                        ).colorScheme.shadow.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: loading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              message.text,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    height: 1.35,
                                  ),
                            ),
                          ],
                        )
                      : Text(
                          message.text,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: isUser
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                                height: 1.38,
                                fontWeight: FontWeight.w500,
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
}

class _MiniRobot extends StatelessWidget {
  const _MiniRobot();

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 44, height: 44, child: _RobotAvatar(size: 44));
  }
}
