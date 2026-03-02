import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:travelink/screens/dashboard/event_buyer_screen.dart';

class BusinessSalesScreen extends StatefulWidget {
  const BusinessSalesScreen({super.key});

  @override
  State<BusinessSalesScreen> createState() => _BusinessSalesScreenState();
}

class _BusinessSalesScreenState extends State<BusinessSalesScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    // 🔹 Get business account id
    final business = await supabase
        .from('business_accounts')
        .select('id')
        .eq('user_id', user.id)
        .single();

    final businessId = business['id'];

    // 🔹 Get events
    final response = await supabase
        .from('events')
        .select()
        .eq('business_id', businessId)
        .order('created_at', ascending: false);

    setState(() {
      _events = List<Map<String, dynamic>>.from(response);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Sales"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
              ? const Center(child: Text("No events found"))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final event = _events[index];
                    return _buildEventCard(event);
                  },
                ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final imageUrl = event['event_image_url'];
    final title = event['title'];
    final price = (event['offer_price'] ?? event['regular_price']).toDouble();
    final sold = event['sold_count'] ?? 0;
    final total = event['total_limit'] ?? 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventBuyersScreen(event: event),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F5FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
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
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text("Price: \$${price.toStringAsFixed(2)}"),
                  const SizedBox(height: 4),
                  Text("Sold: $sold / $total"),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
