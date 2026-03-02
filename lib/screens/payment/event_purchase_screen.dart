import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:travelink/services/payment/payment_service.dart';
import 'package:travelink/screens/explore_screen.dart';

class EventPurchaseScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventPurchaseScreen({
    super.key,
    required this.event,
  });

  @override
  State<EventPurchaseScreen> createState() => _EventPurchaseScreenState();
}

class _EventPurchaseScreenState extends State<EventPurchaseScreen> {
  final supabase = Supabase.instance.client;
  final paymentService = PaymentService();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  final _cardNumberController = TextEditingController();
  final _expController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardHolderController = TextEditingController();

  String _paymentMethod = "card";
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cardNumberController.dispose();
    _expController.dispose();
    _cvvController.dispose();
    _cardHolderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;

    final imageUrl = event['event_image_url'];
    final title = event['title'] ?? '';
    final price = (event['offer_price'] ?? event['regular_price']).toDouble();

    final totalLimit = event['total_limit'] ?? 0;
    final sold = event['sold_count'] ?? 0;
    final available = sold < totalLimit;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Confirm Booking"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: (!available || _loading) ? null : _handlePayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C2BD9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    "Book Now & Pay",
                    style: TextStyle(fontSize: 16),
                  ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// 🔹 PRODUCT SUMMARY
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EEFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imageUrl ?? '',
                      height: 70,
                      width: 70,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "\$${price.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),

            /// 🔹 BOOKING DETAILS
            const Text(
              "Booking Details",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            _input(_nameController, "Full Name"),
            _input(_emailController, "Email"),
            _input(_phoneController, "Phone"),

            const SizedBox(height: 20),

            /// 🔹 PAYMENT METHOD
            const Text(
              "Payment Method",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            RadioListTile(
              value: "card",
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() {
                _paymentMethod = v!;
              }),
              title: const Text("Credit/Debit Card"),
            ),

            if (_paymentMethod == "card") ...[
              _input(_cardNumberController, "Card Number"),
              Row(
                children: [
                  Expanded(child: _input(_expController, "Exp.")),
                  const SizedBox(width: 10),
                  Expanded(child: _input(_cvvController, "CVV")),
                ],
              ),
              _input(_cardHolderController, "Cardholder Name"),
            ],

            RadioListTile(
              value: "bkash",
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() {
                _paymentMethod = v!;
              }),
              title: const Text("bKash"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(TextEditingController controller, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: const Color(0xFFF6F5FF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handlePayment() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();

    // 🔴 Validation
    if (name.isEmpty) {
      _showError("Full name is required");
      return;
    }

    if (email.isEmpty || !email.contains("@")) {
      _showError("Valid email is required");
      return;
    }

    if (phone.isEmpty || phone.length < 8) {
      _showError("Valid phone number is required");
      return;
    }

    if (_paymentMethod == "card") {
      if (_cardNumberController.text.trim().isEmpty ||
          _expController.text.trim().isEmpty ||
          _cvvController.text.trim().isEmpty ||
          _cardHolderController.text.trim().isEmpty) {
        _showError("All card details are required");
        return;
      }
    }

    setState(() => _loading = true);

    try {
      final price =
          (widget.event['offer_price'] ?? widget.event['regular_price'])
              .toDouble();

      await paymentService.purchaseEvent(
        eventId: widget.event['id'],
        buyerName: name,
        buyerPhone: phone,
        buyerEmail: email,
        price: price,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booked successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      _showError(e.toString());
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }
}
