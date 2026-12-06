import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projectfyp/chatscreen.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Chatinfo extends StatefulWidget {
  const Chatinfo({super.key});

  @override
  State<Chatinfo> createState() => _ChatinfoState();
}

class _ChatinfoState extends State<Chatinfo> {
  final TextEditingController searchController = TextEditingController();

  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  String createChatId(String otherUserId) {
    final ids = [currentUserId, otherUserId];
    ids.sort();
    return ids.join('_');
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "WhatsApp",
          style: TextStyle(
            color: Color(0xFF128C7E),
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.camera_alt, size: 30),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_vert, size: 30),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: 10,
              right: 10,
              top: 6,
              bottom: 20,
            ),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Ask Meta AI or Search",
                hintStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black26,
                ),
                prefixIcon: const Icon(Icons.search, size: 25),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No users found"));
                }

                final users = snapshot.data!.docs
                    .where((doc) => doc.id != currentUserId)
                    .toList();

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final userDoc = users[index];
                    final String userId = userDoc.id;

                    final userData = userDoc.data() as Map<String, dynamic>;

                    debugPrint("USER ID: ${userDoc.id}");
                    debugPrint("USER DATA: $userData");
                    debugPrint("USER NAME: ${userData['name']}");

                    final String name = (userData['name'] ?? 'Unknown')
                        .toString();

                    final String phone = (userData['phone'] ?? '').toString();

                    final String profileimage = (userData['profileimage'] ?? '')
                        .toString();

                    final String chatId = createChatId(userId);

                    return StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('chats')
                          .doc(chatId)
                          .snapshots(),
                      builder: (context, chatSnapshot) {
                        String lastMessage = "";
                        String lastMessageTime = "";

                        if (chatSnapshot.hasData && chatSnapshot.data!.exists) {
                          final chatData =
                              chatSnapshot.data!.data()
                                  as Map<String, dynamic>? ??
                              {};

                          lastMessage = (chatData['lastmassage'] ?? '')
                              .toString();

                          final timestamp = chatData['lastmassagetime'];

                          if (timestamp is Timestamp) {
                            lastMessageTime = DateFormat(
                              'hh:mm a',
                            ).format(timestamp.toDate());
                          }
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () async {
                              final participants = [currentUserId, userId]
                                ..sort();

                              await FirebaseFirestore.instance
                                  .collection('chats')
                                  .doc(chatId)
                                  .set({
                                    'participants': participants,
                                  }, SetOptions(merge: true));

                              if (!context.mounted) return;

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatScreen(
                                    chatId: chatId,
                                    name: name,
                                    lastmassage: lastMessage,
                                    lastmassagetime: lastMessageTime,
                                  ),
                                ),
                              );
                            },
                            leading: SizedBox(
                              width: 50,
                              height: 50,
                              child: CircleAvatar(
                                radius: 25,
                                backgroundImage: profileimage.isNotEmpty
                                    ? NetworkImage(profileimage)
                                    : null,
                                child: profileimage.isEmpty
                                    ? Text(
                                        name.isNotEmpty
                                            ? name[0].toUpperCase()
                                            : "?",
                                        style: const TextStyle(fontSize: 20),
                                      )
                                    : null,
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            subtitle: Text(
                              lastMessage.isNotEmpty ? lastMessage : phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: lastMessageTime.isNotEmpty
                                ? Text(
                                    lastMessageTime,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
