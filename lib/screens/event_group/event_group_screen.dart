import 'package:flutter/material.dart';
import 'package:travelink/services/event_group/event_group_chat_service.dart';
import 'event_group_chat_screen.dart';

class EventGroupsScreen extends StatefulWidget {
  const EventGroupsScreen({super.key});

  @override
  State<EventGroupsScreen> createState() =>
      _EventGroupsScreenState();
}

class _EventGroupsScreenState
    extends State<EventGroupsScreen> {
  final service = GroupChatService();
  bool _loading = true;
  List<Map<String, dynamic>> _groups = [];

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    final data = await service.getMyGroups();

    setState(() {
      _groups = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Event Groups"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _groups.isEmpty
          ? const Center(child: Text("No groups yet"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _groups.length,
        itemBuilder: (context, index) {
          final group =
          _groups[index]['event_groups'];

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      EventGroupChatScreen(
                        groupId: group['id'],
                        groupName:
                        group['group_name'],
                        groupImage:
                        group['group_image'],
                      ),
                ),
              );
            },
            child: Container(
              margin:
              const EdgeInsets.only(bottom: 12),
              padding:
              const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                const Color(0xFFF5F5F5),
                borderRadius:
                BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundImage:
                    NetworkImage(
                        group['group_image']),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      group['group_name'],
                      style:
                      const TextStyle(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}