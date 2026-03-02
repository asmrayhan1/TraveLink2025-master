import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentService {
  final supabase = Supabase.instance.client;

  Future<void> purchaseEvent({
    required String eventId,
    required String buyerName,
    required String buyerPhone,
    required String buyerEmail,
    required double price,
  }) async {

    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception("Not authenticated");
    }

    /// 🔹 1️⃣ Check if user already purchased this event
    final existingPurchase = await supabase
        .from('event_purchases')
        .select('id')
        .eq('event_id', eventId)
        .eq('buyer_user_id', user.id)
        .maybeSingle();

    if (existingPurchase != null) {
      throw Exception("You have already purchased this event");
    }

    /// 🔹 2️⃣ Get latest event info
    final event = await supabase
        .from('events')
        .select('sold_count, total_limit')
        .eq('id', eventId)
        .single();

    final sold = (event['sold_count'] ?? 0) as int;
    final total = (event['total_limit'] ?? 0) as int;

    if (sold >= total) {
      throw Exception("Event is sold out");
    }

    /// 🔹 3️⃣ Insert purchase
    await supabase.from('event_purchases').insert({
      'event_id': eventId,
      'buyer_user_id': user.id,
      'buyer_name': buyerName,
      'buyer_phone': buyerPhone,
      'buyer_email': buyerEmail,
      'price_at_purchase': price,
    });

    /// 🔹 4️⃣ Increment sold_count
    await supabase
        .from('events')
        .update({'sold_count': sold + 1})
        .eq('id', eventId);
  }
}