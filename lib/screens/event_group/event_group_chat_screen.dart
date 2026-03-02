import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:travelink/services/event_group/event_group_chat_service.dart';

class EventGroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String groupImage;

  const EventGroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.groupImage,
  });

  @override
  State<EventGroupChatScreen> createState() =>
      _EventGroupChatScreenState();
}

class _EventGroupChatScreenState
    extends State<EventGroupChatScreen> {
  final service = GroupChatService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final currentUser = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage:
              NetworkImage(widget.groupImage),
            ),
            const SizedBox(width: 10),
            Text(widget.groupName),
          ],
        ),
      ),
      body: Column(
        children: [

          /// 🔹 REALTIME MESSAGES
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: service.streamMessages(widget.groupId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }

                final messages = snapshot.data!;

                // 🔥 sort manually
                messages.sort((a, b) =>
                    DateTime.parse(a['created_at'])
                        .compareTo(
                        DateTime.parse(b['created_at'])));

                // 🔥 auto scroll after frame
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(
                        _scrollController.position.maxScrollExtent);
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe =
                        msg['sender_id'] == currentUser?.id;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment:
                        isMe
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [

                          if (!isMe)
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor:
                                  Colors.grey.shade300,
                                  backgroundImage:
                                  (msg['sender_avatar'] !=
                                      null &&
                                      msg['sender_avatar']
                                          .toString()
                                          .isNotEmpty)
                                      ? NetworkImage(
                                      msg['sender_avatar'])
                                      : null,
                                  child: (msg['sender_avatar'] ==
                                      null ||
                                      msg['sender_avatar']
                                          .toString()
                                          .isEmpty)
                                      ? Text(
                                    msg['sender_name']
                                        .toString()
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style:
                                    const TextStyle(
                                      fontSize: 10,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  )
                                      : null,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  msg['sender_name'] ??
                                      'User',
                                  style:
                                  const TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                          Container(
                            margin:
                            const EdgeInsets.symmetric(
                                vertical: 4),
                            padding:
                            const EdgeInsets.all(
                                10),
                            decoration:
                            BoxDecoration(
                              color: isMe
                                  ? const Color(
                                  0xFF6C2BD9)
                                  : const Color(
                                  0xFFF1F1F1),
                              borderRadius:
                              BorderRadius
                                  .circular(12),
                            ),
                            child: Text(
                              msg['message'],
                              style: TextStyle(
                                color: isMe
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          /// 🔹 INPUT AREA
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: "Write a message...",
                        filled: true,
                        fillColor:
                        const Color(0xFFF6F5FF),
                        border:
                        OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(
                              25),
                          borderSide:
                          BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor:
                    const Color(0xFF6C2BD9),
                    child: IconButton(
                      icon: const Icon(
                        Icons.send,
                        color: Colors.white,
                      ),
                      onPressed: () async {
                        if (_controller.text
                            .trim()
                            .isEmpty) return;

                        await service.sendMessage(
                          groupId:
                          widget.groupId,
                          message:
                          _controller.text,
                        );

                        _controller.clear();
                      },
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}