import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/ai_service.dart';
import '../utils/constants.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AIService(),
      child: Scaffold(
        backgroundColor: AppTheme.bg(context),
        appBar: AppBar(
          backgroundColor: AppTheme.card(context),
          title: Row(
            children: [
              Icon(Icons.auto_awesome, color: AppTheme.borderColor(context)),
              const SizedBox(width: 10),
              Text(context.l10n.aiDesigner, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            Consumer<AIService>(
              builder: (context, ai, _) => IconButton(
                icon: const Icon(Icons.refresh, color: Colors.grey),
                tooltip: context.l10n.clearChat,
                onPressed: () => ai.clearChat(),
              ),
            ),
          ],
        ),
        body: Consumer<AIService>(
          builder: (context, aiService, _) {
            final messages = aiService.messages.toList();

            return Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.chat_bubble_outline_rounded, size: 64, color: AppTheme.borderColor(context).withOpacity(0.5)),
                                const SizedBox(height: 16),
                                Text(
                                  context.l10n.aiWelcome,
                                  style: TextStyle(color: AppTheme.text(context), fontSize: 16, fontWeight: FontWeight.w600),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  context.l10n.aiExample,
                                  style: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: messages.length,
                          itemBuilder: (_, index) {
                            final msg = messages[index];
                            final isUser = msg['role'] == 'user';
                            return Align(
                              alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                padding: const EdgeInsets.all(14),
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                decoration: BoxDecoration(
                                  color: isUser ? AppTheme.borderColor(context) : AppTheme.card(context),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isUser ? Colors.transparent : AppTheme.borderColor(context).withOpacity(0.3),
                                  ),
                                ),
                                child: Text(
                                  msg['content'] ?? '',
                                  style: TextStyle(
                                    color: isUser ? AppTheme.onAccent(context) : AppTheme.text(context),
                                    fontSize: 14,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (aiService.isLoading)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppTheme.borderColor(context), strokeWidth: 2)),
                        const SizedBox(width: 10),
                        Text(context.l10n.aiThinking, style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.card(context),
                    border: Border(top: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.2))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          style: TextStyle(color: AppTheme.text(context)),
                          decoration: InputDecoration(
                            hintText: context.l10n.aiInputHint,
                            hintStyle: TextStyle(color: AppTheme.subtext(context)),
                            filled: true,
                            fillColor: AppTheme.bg(context),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                          onSubmitted: (val) async {
                            if (val.trim().isEmpty) return;
                            final text = val.trim();
                            _controller.clear();
                            await aiService.sendMessage(
                              text,
                              Localizations.localeOf(context).languageCode,
                              matchesLabel: context.l10n.catalogueMatches,
                              noMatchesMessage: context.l10n.catalogueNoMatches,
                              catalogueUnavailableMessage: context.l10n.catalogueUnavailable,
                              priceNote: context.l10n.cataloguePriceNote,
                            );
                            _scrollToBottom();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(Icons.send_rounded, color: AppTheme.borderColor(context)),
                        onPressed: () async {
                          final text = _controller.text.trim();
                          if (text.isEmpty) return;
                          _controller.clear();
                          await aiService.sendMessage(
                              text,
                              Localizations.localeOf(context).languageCode,
                              matchesLabel: context.l10n.catalogueMatches,
                              noMatchesMessage: context.l10n.catalogueNoMatches,
                              catalogueUnavailableMessage: context.l10n.catalogueUnavailable,
                              priceNote: context.l10n.cataloguePriceNote,
                            );
                          _scrollToBottom();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
