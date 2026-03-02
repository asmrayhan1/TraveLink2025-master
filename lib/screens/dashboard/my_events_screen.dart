import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:travelink/screens/dashboard/edit_event_screen.dart';
import 'package:travelink/services/event_service.dart';
import 'event_detail_screen.dart';

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({super.key});

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> {
  final supabase = Supabase.instance.client;
  final eventService = EventService();

  List<Map<String, dynamic>> _events = [];
  bool _loading = true;
  String? _businessName;
  String? _logoUrl;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception("Not authenticated");

    // 🔹 Get business account
    final business = await supabase.from('business_accounts').select('agency_name, logo_url').eq('id', user.id).single();

    final businessName = business['agency_name'];
    final logoUrl = business['logo_url'];

    // 🔹 Get events
    final response = await supabase
        .from('events')
        .select()
        .eq('business_id', user.id)
        .order('created_at', ascending: false);

    setState(() {
      _events = List<Map<String, dynamic>>.from(response);
      _businessName = businessName;
      _logoUrl = logoUrl;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Events"),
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
          return _EventCard(
            event: event,
            businessName: _businessName ?? '',
            logoUrl: _logoUrl,
          );
        },
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final String businessName;
  final String? logoUrl;

  const _EventCard({
    required this.event,
    required this.businessName,
    required this.logoUrl,
  });

  String _timeAgo(String? createdAt) {
    if (createdAt == null) return '';

    final date = DateTime.parse(createdAt);
    final diff = DateTime.now().difference(date);

    if (diff.inDays > 0) return "${diff.inDays}d ago";
    if (diff.inHours > 0) return "${diff.inHours}h ago";
    if (diff.inMinutes > 0) return "${diff.inMinutes}m ago";
    return "Just now";
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = event['event_image_url'];
    final location = event['location'] ?? '';
    final title = event['title'] ?? '';
    final regularPrice = event['regular_price'] ?? 0;
    final offerPrice = event['offer_price'];
    final totalLimit = event['total_limit'] ?? 0;
    final soldCount = event['sold_count'] ?? 0;
    final createdAt = event['created_at'];

    final available = soldCount < totalLimit;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailScreen(event: event),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// 🔹 TOP HEADER (Logo + Name + Status + 3 dot)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Logo
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage:
                  logoUrl != null ? NetworkImage(logoUrl!) : null,
                ),

                const SizedBox(width: 10),

                /// Name + Location + Time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// Name + Available + 3 dot
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              businessName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),

                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius:
                              BorderRadius.circular(6),
                              border: Border.all(
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                            child: Text(
                              available
                                  ? "Available"
                                  : "Not Available",
                              style: TextStyle(
                                fontSize: 10,
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                          ),

                          /// 3 DOT MENU
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 20),
                            onSelected: (value) async{
                              if (value == "edit") {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditEventScreen(event: event),
                                  ),
                                );

                                if (result == true) {
                                  // tell parent to refresh
                                  Navigator.pop(context, true);
                                }
                              } else if (value == "delete") {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (context) {
                                    return AlertDialog(
                                      title: const Text("Delete Event"),
                                      content: const Text(
                                          "Are you sure you want to delete this event?"),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text("Cancel"),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text(
                                            "Delete",
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                );

                                if (confirm == true) {
                                  await EventService()
                                      .deleteEvent(event['id']);

                                  if (!context.mounted) return;

                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text("Event deleted"),
                                    ),
                                  );

                                  Navigator.pop(context, true);
                                }
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: "edit",
                                child: Text("Edit"),
                              ),
                              PopupMenuItem(
                                value: "delete",
                                child: Text("Delete"),
                              ),
                            ],
                          ),
                        ],
                      ),

                      /// Location + Time ago
                      Text(
                        "$location • ${_timeAgo(createdAt)}",
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            /// 🔹 EVENT IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl ?? '',
                width: double.infinity,
                height: 160,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(height: 8),

            /// Title
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            /// Regular Price
            Text(
              "Regular Price: $regularPrice",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            /// Offer Price
            if (offerPrice != null)
              Text.rich(
                TextSpan(
                  text: "Offer Price: ",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    WidgetSpan(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.yellow,
                          borderRadius:
                          BorderRadius.circular(4),
                        ),
                        child: Text(
                          "$offerPrice",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 4),

            /// Sold
            Text(
              "Sold: $soldCount / $totalLimit",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}