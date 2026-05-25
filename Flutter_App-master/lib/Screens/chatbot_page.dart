import 'package:flutter/material.dart';
import 'package:dash_chat_2/dash_chat_2.dart';
import '../Service/ai_assistant_service.dart';

class ChatbotPage extends StatefulWidget {
  final String userEmail;

  const ChatbotPage({super.key, required this.userEmail});

  @override
  _ChatbotPageState createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final AIAssistantService _aiService = AIAssistantService();
  List<ChatMessage> messages = [];

  final ChatUser _currentUser = ChatUser(
    id: '1',
    firstName: 'You',
  );

  final ChatUser _botUser = ChatUser(
    id: '2',
    firstName: 'Egypt Railway AI',
    profileImage: 'https://cdn-icons-png.flaticon.com/512/4712/4712035.png',
  );

  @override
  void initState() {
    super.initState();
    messages.insert(
      0,
      ChatMessage(
        text: "Hello! I'm your AI Travel Assistant. How can I help you today?",
        user: _botUser,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> _handleSend(ChatMessage message) async {
    setState(() {
      messages.insert(0, message);
    });

    setState(() {
      messages.insert(0, ChatMessage(
          text: "Egypt Railway AI Typing...",
          user: _botUser,
          createdAt: DateTime.now(),
          customProperties: {'isTyping': true}
      ));
    });

    try {
      final responseText = await _aiService.sendMessage(message.text, email: widget.userEmail);

      setState(() {
        messages.removeAt(0);

        messages.insert(
          0,
          ChatMessage(
            text: responseText,
            user: _botUser,
            createdAt: DateTime.now(),
          ),
        );
      });
    } catch (e) {
      setState(() {
        messages.removeAt(0);
        messages.insert(
          0,
          ChatMessage(
            text: "Sorry, I ran into an issue: $e",
            user: _botUser,
            createdAt: DateTime.now(),
          ),
        );
      });
    }
  }

  void _sendQuickQuery(String query) {
    final message = ChatMessage(
      text: query,
      user: _currentUser,
      createdAt: DateTime.now(),
    );
    _handleSend(message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Travel Assistant'),
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            height: 60,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildQuickActionChip("Show Available Trains", () => _sendQuickQuery("What trains are available in Egypt?")),
                _buildQuickActionChip("Find a Trip", () => _sendQuickQuery("Search for trips to Alexandria.")),
                _buildQuickActionChip("Check Ticket Price", () => _sendQuickQuery("How much is a ticket to Aswan?")),
              ],
            ),
          ),
          Expanded(
            child: DashChat(
              currentUser: _currentUser,
              onSend: _handleSend,
              messages: messages,
              messageOptions: const MessageOptions(
                showOtherUsersAvatar: true,
                showTime: true,
              ),
              inputOptions: const InputOptions(
                inputDecoration: InputDecoration(
                    hintText: "Ask about trips, schedules, fares...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10)
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionChip(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onPressed: onTap,
        backgroundColor: Colors.blue.shade50,
      ),
    );
  }
}