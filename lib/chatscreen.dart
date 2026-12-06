import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String name;
  final String lastmassage;
  final String lastmassagetime;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.name,
    required this.lastmassage,
    required this.lastmassagetime,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController = TextEditingController();

  final FirebaseAuth auth = FirebaseAuth.instance;

  Future<void> sendMessage() async {
    final String message = messageController.text.trim();

    if (message.isEmpty) return;

    final user = auth.currentUser;

    if (user == null) return;

    final now = Timestamp.now();

    try {
      final chatRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId);

      // Save message with sender ID
      await chatRef.collection('messages').add({
        'text': message,
        'time': now,
        'senderId': user.uid,
        'status': 'sent',
        'deliveredTo': [],
      });

      await chatRef.set({
        'lastmassage': message,
        'lastmassagetime': now,
      }, SetOptions(merge: true));

      messageController.clear();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),

      appBar: AppBar(
        backgroundColor: const Color(0xFF128C7E),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const CircleAvatar(radius: 18, child: Icon(Icons.person, size: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.videocam)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.call)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert)),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('time', descending: false)
                  .snapshots(),

              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No messages yet'));
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,

                  itemBuilder: (context, index) {
                    final msgData =
                        messages[index].data() as Map<String, dynamic>;

                    final String text = msgData['text']?.toString() ?? '';
                    final String messageId = messages[index].id;
                    final String senderId =
                        msgData['senderId']?.toString() ?? '';

                    final String? currentUserId = auth.currentUser?.uid;

                    final bool isMe =
                        currentUserId != null && senderId == currentUserId;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,

                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),

                        child: GestureDetector(
                          onLongPress: () {
                            if (!isMe) return;

                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete Message?'),
                                content: const Text(
                                  'Do you want to delete this message?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      Navigator.pop(context);

                                      await FirebaseFirestore.instance
                                          .collection('chats')
                                          .doc(widget.chatId)
                                          .collection('messages')
                                          .doc(messageId)
                                          .delete();
                                    },
                                    child: const Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: Card(
                            child: Card(
                              elevation: 1,
                              color: isMe
                                  ? const Color(0xFFE7FFDB)
                                  : Colors.white,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),

                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),

                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      text,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    if (isMe)
                                      const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: Colors.grey,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Message input area
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.white,

            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    textCapitalization: TextCapitalization.sentences,

                    onSubmitted: (_) => sendMessage(),

                    decoration: InputDecoration(
                      hintText: 'Message',
                      prefixIcon: const Icon(Icons.emoji_emotions),
                      suffixIcon: const Icon(Icons.attach_file),
                      filled: true,
                      fillColor: Colors.grey.shade100,

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 5),

                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFF128C7E),

                  child: IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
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
