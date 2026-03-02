import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EventService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get logged-in business id
  Future<String> getBusinessId() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final response = await _supabase
        .from('business_accounts')
        .select('id')
        .eq('user_id', user.id);

    if (response.isEmpty) {
      throw Exception('No business account found for this user');
    }

    return response.first['id'] as String;
  }

  Future<void> createEvent({
    required String businessId,
    required String title,
    required String description,
    required double regularPrice,
    double? offerPrice,
    required int totalLimit,
    required String eventType,
    required String location,
    File? imageFile,
    Uint8List? webImageBytes,
  }) async {
    try {
      final supabase = Supabase.instance.client;

      final fileName =
          '${DateTime
          .now()
          .millisecondsSinceEpoch}.jpg';
      final filePath = 'event-images/$fileName';

      // 🔥 Upload image (Web + Mobile support)
      if (kIsWeb) {
        if (webImageBytes == null) {
          throw Exception("Image bytes missing for web upload");
        }

        await supabase.storage
            .from('event-images')
            .uploadBinary(
          filePath,
          webImageBytes,
          fileOptions: const FileOptions(
            upsert: false,
          ),
        );
      } else {
        if (imageFile == null) {
          throw Exception("Image file missing for mobile upload");
        }

        await supabase.storage
            .from('event-images')
            .upload(
          filePath,
          imageFile,
          fileOptions: const FileOptions(
            upsert: false,
          ),
        );
      }

      final imageUrl = supabase.storage
          .from('event-images')
          .getPublicUrl(filePath);

      // 🔥 Insert event into DB
      await supabase.from('events').insert({
        'business_id': businessId,
        'title': title,
        'description': description,
        'location': location,
        'regular_price': regularPrice,
        'offer_price': offerPrice,
        'total_limit': totalLimit,
        'event_type': eventType,
        'event_image_url': imageUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to create event: $e');
    }
  }


  Future<void> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String location,
    required double regularPrice,
    required double offerPrice,
    required int totalLimit,
    required String eventType,
    File? imageFile,
    Uint8List? webImageBytes,
  }) async {
    final supabase = Supabase.instance.client;

    String? imageUrl;

    // 🔥 If new image selected → upload
    if (imageFile != null || webImageBytes != null) {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = 'event-images/$fileName';

      if (kIsWeb && webImageBytes != null) {
        await supabase.storage
            .from('event-images')
            .uploadBinary(filePath, webImageBytes);
      } else if (imageFile != null) {
        await supabase.storage
            .from('event-images')
            .upload(filePath, imageFile);
      }

      imageUrl = supabase.storage
          .from('event-images')
          .getPublicUrl(filePath);
    }

    final updateData = {
      'title': title,
      'description': description,
      'location': location,
      'regular_price': regularPrice,
      'offer_price': offerPrice,
      'total_limit': totalLimit,
      'event_type': eventType,
    };

    if (imageUrl != null) {
      updateData['event_image_url'] = imageUrl;
    }

    await supabase
        .from('events')
        .update(updateData)
        .eq('id', eventId);
  }


  Future<void> deleteEvent(String eventId) async {
    final supabase = Supabase.instance.client;

    await supabase
        .from('events')
        .delete()
        .eq('id', eventId);
  }
}