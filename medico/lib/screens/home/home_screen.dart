import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/ai_service.dart';
import '../../services/firestore_service.dart';
import '../flowchart/flowchart_screen.dart';
import '../schematic/schematic_screen.dart';
import '../auth/login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _aiService = AiService();
  final List<_ChatMessage> _messages = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _messages.add(_ChatMessage(
      text: "👋 **Hello! I'm Medico AI**\n\nAsk me about any medical topic and I'll give you:\n\n1. **Detailed explanation** with examples\n2. **📊 Flowchart** — visual diagram\n3. **📝 Schematic** — step-by-step notes\n\n*Try: \"Explain SLE pathogenesis\"*",
      isUser: false,
    ));
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent + 100, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _sendMessage([String? overrideText]) async {
    final text = overrideText ?? _messageCtrl.text.trim();
    if (text.isEmpty || _loading) return;
    if (overrideText == null) _messageCtrl.clear();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _loading = true;
    });
    _scrollToBottom();

    final response = await _aiService.sendMessage(text);

    if (!mounted) return;
    setState(() => _loading = false);

    if (response['type'] == 'flowchart') {
      final flowchartData = response['data'] as Map<String, dynamic>;
      final hasSchematic = flowchartData['schematic'] != null &&
          flowchartData['schematic'] is List &&
          (flowchartData['schematic'] as List).isNotEmpty;

      setState(() {
        _messages.add(_ChatMessage(
          text: '✅ **Generated:** ${flowchartData['title'] ?? 'Medical Diagram'}',
          isUser: false,
          flowchartData: flowchartData,
          hasSchematic: hasSchematic,
        ));
      });
      _scrollToBottom();
      // Extra scroll after render
      Future.delayed(const Duration(milliseconds: 600), () {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

      // Save to Firestore
      try {
        final auth = context.read<AuthService>();
        final fs = context.read<FirestoreService>();
        if (auth.currentUser != null) {
          await fs.saveFlowchart(auth.currentUser!.uid, flowchartData);
        }
      } catch (_) {}
    } else if (response['type'] == 'text') {
      setState(() {
        _messages.add(_ChatMessage(text: response['message']?.toString() ?? '', isUser: false));
      });
      _scrollToBottom();
    } else {
      setState(() {
        _messages.add(_ChatMessage(text: '⚠️ ${response['message'] ?? 'Something went wrong.'}', isUser: false));
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Medico AI', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF00E676), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('Online', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
              ],
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) async {
              if (v == 'logout') {
                await context.read<AuthService>().signOut();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
              } else if (v == 'clear') {
                _aiService.clearHistory();
                setState(() {
                  _messages.clear();
                  _messages.add(_ChatMessage(text: "💬 Chat cleared. Ask me about any medical topic!", isUser: false));
                });
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'clear', child: Text('Clear Chat')),
              const PopupMenuItem(value: 'logout', child: Text('Log Out')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(height: 1, color: const Color(0xFF2196F3).withValues(alpha: 0.3)),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 100),
              itemCount: _messages.length + (_loading ? 1 : 0),
              itemBuilder: (ctx, i) {
                if (i == _messages.length) return _buildTypingIndicator();
                return _buildMessageBubble(_messages[i]);
              },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(_ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender label
          Padding(
            padding: EdgeInsets.only(bottom: 4, left: msg.isUser ? 0 : 4, right: msg.isUser ? 4 : 0),
            child: msg.isUser
                ? Text('You', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.4)))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(color: const Color(0xFF2196F3).withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: const Icon(Icons.smart_toy_rounded, size: 14, color: Color(0xFF2196F3)),
                      ),
                      const SizedBox(width: 6),
                      Text('Medico AI', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.4))),
                    ],
                  ),
          ),
          // Bubble — with buttons INSIDE so they're always visible
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: msg.isUser ? const Color(0xFF2196F3) : const Color(0xFF1C2333),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
                bottomRight: Radius.circular(msg.isUser ? 4 : 16),
              ),
              border: msg.isUser ? null : Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text
                msg.isUser
                    ? Text(msg.text, style: const TextStyle(fontSize: 15, height: 1.4, color: Colors.white))
                    : MarkdownBody(
                        data: msg.text,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: const TextStyle(fontSize: 14.5, height: 1.6, color: Colors.white),
                          strong: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Color(0xFF64B5F6)),
                          em: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.white.withValues(alpha: 0.7)),
                          listBullet: const TextStyle(fontSize: 14, color: Color(0xFF00E676)),
                          h1: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          h2: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF64B5F6)),
                          h3: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF64B5F6)),
                          blockquoteDecoration: BoxDecoration(
                            color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border(left: BorderSide(color: const Color(0xFF2196F3).withValues(alpha: 0.5), width: 3)),
                          ),
                          code: const TextStyle(fontSize: 13, color: Color(0xFF00E676), backgroundColor: Colors.black26),
                        ),
                      ),

                // Buttons INSIDE the bubble
                if (msg.flowchartData != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.only(top: 12),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1)))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tap to view:', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              icon: const Icon(Icons.account_tree_outlined, size: 16),
                              label: const Text('📊 Flowchart', style: TextStyle(fontSize: 13)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              ),
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => FlowchartScreen(data: msg.flowchartData!)));
                              },
                            ),
                            if (msg.hasSchematic)
                              ElevatedButton.icon(
                                icon: const Icon(Icons.format_list_numbered, size: 16),
                                label: const Text('📝 Schematic', style: TextStyle(fontSize: 13)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00E676),
                                  foregroundColor: Colors.black87,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                ),
                                onPressed: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => SchematicScreen(data: msg.flowchartData!)));
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(color: const Color(0xFF2196F3).withValues(alpha: 0.2), shape: BoxShape.circle),
            child: const Icon(Icons.smart_toy_rounded, size: 14, color: Color(0xFF2196F3)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFF1C2333), borderRadius: BorderRadius.circular(16)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PulsingDot(delay: 0),
                SizedBox(width: 6),
                _PulsingDot(delay: 200),
                SizedBox(width: 6),
                _PulsingDot(delay: 400),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C2333),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: TextField(
                controller: _messageCtrl,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ask about treatments, diagnosis...',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _sendMessage(),
            child: Container(
              width: 44, height: 44,
              decoration: const BoxDecoration(color: Color(0xFF2196F3), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_upward, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final Map<String, dynamic>? flowchartData;
  final bool hasSchematic;
  _ChatMessage({required this.text, required this.isUser, this.flowchartData, this.hasSchematic = false});
}

class _PulsingDot extends StatefulWidget {
  final int delay;
  const _PulsingDot({required this.delay});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    Future.delayed(Duration(milliseconds: widget.delay), () { if (mounted) _ctrl.repeat(reverse: true); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: 8, height: 8,
        decoration: BoxDecoration(
          color: Color.lerp(Colors.white24, const Color(0xFF2196F3), _anim.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
