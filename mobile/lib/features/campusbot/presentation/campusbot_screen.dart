import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/theme/brand_tokens.dart';
import '../../../data/campus_repository.dart';

class CampusBotScreen extends StatefulWidget {
  const CampusBotScreen({super.key});

  @override
  State<CampusBotScreen> createState() => _CampusBotScreenState();
}

class _CampusBotScreenState extends State<CampusBotScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  final List<_ChatMessage> _messages = const [
    _ChatMessage(
      role: 'assistant',
      text: "Hi! I'm CampusBot. I can help you find the perfect PG, hostel, mess, or service near your campus. What are you looking for?",
    ),
  ].toList();

  bool _busy = false;

  static const _prompts = [
    'Find a PG under Rs 6000 with meals',
    "What's the difference between hostel and PG?",
    'Show me flats near campus',
    'Best rated food places',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? forcedMessage]) async {
    final message = (forcedMessage ?? _messageController.text).trim();
    if (message.isEmpty || _busy) return;

    setState(() {
      _busy = true;
      _messages.add(_ChatMessage(role: 'user', text: message));
      _messageController.clear();
    });
    _scrollToBottom();

    try {
      final history = _messages
          .where((entry) => entry.role == 'user' || entry.role == 'assistant')
          .take(_messages.length - 1)
          .map((entry) => ChatTurn(role: entry.role, content: entry.text))
          .toList();

      final reply = await context.read<AppController>().repository.sendCampusBotMessage(
            message: message,
            history: history,
          );

      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            role: 'assistant',
            text: reply.isEmpty
                ? 'I could not generate a reply just now. Please try again.'
                : reply,
          ),
        );
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            role: 'assistant',
            text: 'CampusBot hit a problem: $error',
          ),
        );
      });
      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CampusBot',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This tab uses the same AI backend as the web app, so you can ask planning and accommodation questions directly from Android.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final prompt in _prompts)
                        ActionChip(
                          label: Text(prompt),
                          onPressed: _busy ? null : () => _send(prompt),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final message = _messages[index];
              final isUser = message.role == 'user';
              final bubbleColor = isUser
                  ? theme.colorScheme.primary
                  : BrandTokens.surfaceHighest;
              final textColor = isUser
                  ? theme.colorScheme.onPrimary
                  : BrandTokens.foreground;
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  constraints: const BoxConstraints(maxWidth: 320),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isUser
                          ? theme.colorScheme.primary.withValues(alpha: 0.65)
                          : BrandTokens.border,
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                      height: 1.45,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    enabled: !_busy,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Ask CampusBot anything...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _busy ? null : _send,
                  child: Text(_busy ? '...' : 'Send'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.role,
    required this.text,
  });

  final String role;
  final String text;
}
