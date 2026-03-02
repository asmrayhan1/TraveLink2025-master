import 'package:supabase_flutter/supabase_flutter.dart';

class BkashService {
  final supabase = Supabase.instance.client;

  Future<void> payWithBkash({
    required Map<String, dynamic> event,
    required String name,
    required String email,
    required String phone,
  }) async {

    final price =
    (event['offer_price'] ?? event['regular_price'])
        .toDouble();

    final response =
    await supabase.functions.invoke(
      'create-bkash-payment',
      body: {
        'eventId': event['id'],
        'amount': price,
        'name': name,
        'email': email,
        'phone': phone,
      },
    );

    final paymentUrl =
    response.data['bkashURL'];

    // Open WebView / URL launcher
    // After success backend executes and updates DB
  }
}