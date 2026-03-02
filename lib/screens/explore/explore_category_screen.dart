import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:travelink/screens/dashboard/event_detail_screen.dart';

class ExploreCategoryScreen extends StatefulWidget {
  final String category;
  final String title;

  const ExploreCategoryScreen({
    super.key,
    required this.category,
    required this.title,
  });

  @override
  State<ExploreCategoryScreen> createState() =>
      _ExploreCategoryScreenState();
}

class _ExploreCategoryScreenState
    extends State<ExploreCategoryScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _filteredEvents = [];

  bool _loading = true;
  bool _availableOnly = false;
  bool _gridView = false;

  String _searchQuery = '';
  String _locationQuery = '';
  String _sortType = 'newest';

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final response = await supabase
        .from('events')
        .select('*, business_accounts(agency_name, logo_url)')
        .eq('event_type', widget.category)
        .order('created_at', ascending: false);

    _events = List<Map<String, dynamic>>.from(response);
    _applyFilters();

    setState(() {
      _loading = false;
    });
  }

  void _applyFilters() {
    List<Map<String, dynamic>> temp = List.from(_events);

    // 🔎 Search by title
    if (_searchQuery.isNotEmpty) {
      temp = temp.where((event) {
        final title =
        (event['title'] ?? '').toString().toLowerCase();
        return title.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // 📍 Search by location
    if (_locationQuery.isNotEmpty) {
      temp = temp.where((event) {
        final location =
        (event['location'] ?? '').toString().toLowerCase();
        return location.contains(_locationQuery.toLowerCase());
      }).toList();
    }

    // 🟢 Available only
    if (_availableOnly) {
      temp = temp.where((event) {
        final sold = event['sold_count'] ?? 0;
        final total = event['total_limit'] ?? 0;
        return sold < total;
      }).toList();
    }

    // 💰 Sorting
    if (_sortType == 'price_low') {
      temp.sort((a, b) =>
          (a['regular_price'] ?? 0)
              .compareTo(b['regular_price'] ?? 0));
    } else if (_sortType == 'price_high') {
      temp.sort((a, b) =>
          (b['regular_price'] ?? 0)
              .compareTo(a['regular_price'] ?? 0));
    } else {
      temp.sort((a, b) => DateTime.parse(
          b['created_at'])
          .compareTo(DateTime.parse(a['created_at'])));
    }

    _filteredEvents = temp;
  }

  Future<void> _refresh() async {
    await _loadEvents();
  }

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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            icon:
            Icon(_gridView ? Icons.list : Icons.grid_view),
            onPressed: () {
              setState(() {
                _gridView = !_gridView;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [

          /// SEARCH TITLE
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search by title...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF6F5FF),
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),

          /// LOCATION SEARCH
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search by location...",
                prefixIcon:
                const Icon(Icons.location_on),
                filled: true,
                fillColor: const Color(0xFFF6F5FF),
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _locationQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),

          const SizedBox(height: 8),

          /// FILTER + SORT
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Checkbox(
                  value: _availableOnly,
                  onChanged: (value) {
                    setState(() {
                      _availableOnly =
                          value ?? false;
                      _applyFilters();
                    });
                  },
                ),
                const Text("Available only"),
                const Spacer(),
                DropdownButton<String>(
                  value: _sortType,
                  items: const [
                    DropdownMenuItem(
                        value: 'newest',
                        child: Text("Newest")),
                    DropdownMenuItem(
                        value: 'price_low',
                        child:
                        Text("Price: Low")),
                    DropdownMenuItem(
                        value: 'price_high',
                        child:
                        Text("Price: High")),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _sortType = value!;
                      _applyFilters();
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          /// LIST OR GRID
          Expanded(
            child: _loading
                ? const Center(
                child:
                CircularProgressIndicator())
                : RefreshIndicator(
              onRefresh: _refresh,
              child: _filteredEvents.isEmpty
                  ? const Center(
                  child:
                  Text("No posts found"))
                  : _gridView
                  ? GridView.builder(
                padding:
                const EdgeInsets.all(16),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing:
                  12,
                  mainAxisSpacing:
                  12,
                  childAspectRatio:
                  0.75,
                ),
                itemCount:
                _filteredEvents.length,
                itemBuilder:
                    (context, index) {
                  return _buildGridCard(
                      _filteredEvents[
                      index]);
                },
              )
                  : ListView.builder(
                padding:
                const EdgeInsets.all(16),
                itemCount:
                _filteredEvents.length,
                itemBuilder:
                    (context, index) {
                  return _buildListCard(
                      _filteredEvents[
                      index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard(
      Map<String, dynamic> event) {
    final business = event['business_accounts'];
    final businessName =
        business?['agency_name'] ?? '';
    final logoUrl = business?['logo_url'];

    final imageUrl =
    event['event_image_url'];
    final location =
        event['location'] ?? '';
    final title =
        event['title'] ?? '';
    final regularPrice =
        event['regular_price'] ?? 0;
    final offerPrice =
    event['offer_price'];
    final totalLimit =
        event['total_limit'] ?? 0;
    final soldCount =
        event['sold_count'] ?? 0;
    final createdAt =
    event['created_at'];

    final available =
        soldCount < totalLimit;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                EventDetailScreen(event: event),
          ),
        );
      },
      child: Container(
        margin:
        const EdgeInsets.only(bottom: 16),
        padding:
        const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius:
          BorderRadius.circular(16),
          border:
          Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [

            /// HEADER
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor:
                  Colors.grey.shade200,
                  backgroundImage:
                  logoUrl != null
                      ? NetworkImage(
                      logoUrl)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              businessName,
                              style:
                              const TextStyle(
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding:
                            const EdgeInsets.symmetric(
                                horizontal:
                                6,
                                vertical:
                                2),
                            decoration:
                            BoxDecoration(
                              borderRadius:
                              BorderRadius.circular(
                                  6),
                              border:
                              Border.all(
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                            child: Text(
                              available
                                  ? "Available"
                                  : "Not Available",
                              style:
                              TextStyle(
                                fontSize:
                                10,
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        "$location • ${_timeAgo(createdAt)}",
                        style:
                        const TextStyle(
                          fontSize: 11,
                          color:
                          Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius:
              BorderRadius.circular(12),
              child: Image.network(
                imageUrl ?? '',
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              "Regular Price: $regularPrice",
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight:
                  FontWeight.bold),
            ),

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

            Text(
              "Sold: $soldCount / $totalLimit",
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight:
                  FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridCard(Map<String, dynamic> event) {
    final business = event['business_accounts'];
    final businessName = business?['agency_name'] ?? '';
    final logoUrl = business?['logo_url'];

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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// 🔹 HEADER (LOGO + NAME + STATUS)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage:
                  logoUrl != null ? NetworkImage(logoUrl) : null,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                            child: Text(
                              available ? "A" : "NA",
                              style: TextStyle(
                                fontSize: 9,
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        "$location • ${_timeAgo(createdAt)}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            /// 🔹 IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                imageUrl ?? '',
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(height: 6),

            /// TITLE
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 4),

            /// PRICE
            Text(
              "Regular: $regularPrice",
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),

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

            Text(
              "Sold: $soldCount / $totalLimit",
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight:
                  FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}