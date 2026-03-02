import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StripeService {
  final supabase = Supabase.instance.client;

  Future<void> payWithStripe({
    required Map<String, dynamic> event,
    required String name,
    required String email,
    required String phone,
  }) async {

    final price =
    (event['offer_price'] ?? event['regular_price'])
        .toDouble();

    // 🔹 Call Supabase Edge Function
    final response = await supabase.functions.invoke(
      'create-stripe-payment',
      body: {
        'eventId': event['id'],
        'amount': price,
        'name': name,
        'email': email,
        'phone': phone,
      },
    );

    final clientSecret = response.data['clientSecret'];

    // 🔹 Confirm payment
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters:
      SetupPaymentSheetParameters(
        paymentIntentClientSecret:
        clientSecret,
        merchantDisplayName:
        'TraveLink',
      ),
    );

    await Stripe.instance.presentPaymentSheet();
  }
}