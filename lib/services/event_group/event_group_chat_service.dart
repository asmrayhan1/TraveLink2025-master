import 'package:supabase_flutter/supabase_flutter.dart';

class GroupChatService {
  final supabase = Supabase.instance.client;

  /// Get all groups current user joined
  Future<List<Map<String, dynamic>>> getMyGroups() async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception("Not authenticated");

    final response = await supabase
        .from('event_group_members')
        .select('''
          group_id,
          event_groups (
            id,
            group_name,
            group_image,
            event_id
          )
        ''')
        .eq('user_id', user.id);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Send message
  Future<void> sendMessage({
    required String groupId,
    required String message,
  }) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception("Not authenticated");
    }

    if (message
        .trim()
        .isEmpty) {
      throw Exception("Message cannot be empty");
    }

    final profile = await supabase
        .from('profiles')
        .select('name, avatar_url')
        .eq('id', user.id)
        .maybeSingle();

    final senderName =
        profile?['name'] ?? 'User';

    final senderAvatar =
    (profile?['avatar_url'] != null &&
        profile!['avatar_url']
            .toString()
            .isNotEmpty)
        ? profile['avatar_url']
        : null;

    await supabase.from('event_group_messages').insert({
      'group_id': groupId,
      'sender_id': user.id,
      'sender_name': senderName,
      'sender_avatar': senderAvatar,
      'message': message.trim(),
    });
  }

  /// Realtime stream
  Stream<List<Map<String, dynamic>>> streamMessages(String groupId) {
    return supabase
        .from('event_group_messages')
        .stream(primaryKey: ['id'])
        .eq('group_id', groupId);
  }
}