import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EventBuyersScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventBuyersScreen({
    super.key,
    required this.event,
  });

  @override
  State<EventBuyersScreen> createState() => _EventBuyersScreenState();
}

class _EventBuyersScreenState extends State<EventBuyersScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _buyers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBuyers();
  }

  Future<void> _loadBuyers() async {
    final response = await supabase
        .from('event_purchases')
        .select()
        .eq('event_id', widget.event['id'])
        .order('created_at', ascending: false);

    setState(() {
      _buyers = List<Map<String, dynamic>>.from(response);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.event['event_image_url'];
    final title = widget.event['title'];
    final price = (widget.event['offer_price'] ?? widget.event['regular_price'])
        .toDouble();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Buyers"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          /// 🔹 Product Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFF3EEFF),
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
                    ],
                  ),
                )
              ],
            ),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _buyers.isEmpty
                    ? const Center(child: Text("No buyers yet"))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _buyers.length,
                        itemBuilder: (context, index) {
                          final buyer = _buyers[index];

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  buyer['buyer_name'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text("Email: ${buyer['buyer_email']}"),
                                Text("Phone: ${buyer['buyer_phone']}"),
                                const SizedBox(height: 4),
                                Text("Paid: \$${buyer['price_at_purchase']}"),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
