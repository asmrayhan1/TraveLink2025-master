import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:travelink/services/event_service.dart';

class EditEventScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EditEventScreen({super.key, required this.event});

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _regularPriceController = TextEditingController();
  final _offerPriceController = TextEditingController();
  final _locationController = TextEditingController();
  final _totalLimitController = TextEditingController();

  final eventService = EventService();

  String _selectedCategory = '';

  XFile? _pickedImage;
  Uint8List? _webImageBytes;
  String? _existingImageUrl;

  final categories = const {
    'Travel': 'travel_agency',
    'Guide': 'hotel_booking',
    'Tickets': 'flight_booking',
    'Car Rental': 'car_rental',
  };

  @override
  void initState() {
    super.initState();

    final event = widget.event;

    _titleController.text = event['title'] ?? '';
    _descriptionController.text = event['description'] ?? '';
    _locationController.text = event['location'] ?? '';
    _regularPriceController.text =
        (event['regular_price'] ?? '').toString();
    _offerPriceController.text =
        (event['offer_price'] ?? '').toString();
    _totalLimitController.text =
        (event['total_limit'] ?? '').toString();

    _selectedCategory = event['event_type'] ?? '';
    _existingImageUrl = event['event_image_url'];
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image =
    await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      if (kIsWeb) {
        final bytes = await image.readAsBytes();
        setState(() {
          _pickedImage = image;
          _webImageBytes = bytes;
        });
      } else {
        setState(() {
          _pickedImage = image;
        });
      }
    }
  }

  ImageProvider? _buildImageProvider() {
    if (_pickedImage != null) {
      if (kIsWeb && _webImageBytes != null) {
        return MemoryImage(_webImageBytes!);
      } else {
        return FileImage(File(_pickedImage!.path));
      }
    }

    if (_existingImageUrl != null) {
      return NetworkImage(_existingImageUrl!);
    }

    return null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _regularPriceController.dispose();
    _offerPriceController.dispose();
    _locationController.dispose();
    _totalLimitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageProvider = _buildImageProvider();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Edit Listing"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text("Upload Image"),
            const SizedBox(height: 10),

            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border:
                  Border.all(color: Colors.grey.shade400),
                  image: imageProvider != null
                      ? DecorationImage(
                    image: imageProvider,
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: imageProvider == null
                    ? const Center(
                  child: Text("Tap to upload image"),
                )
                    : null,
              ),
            ),

            const SizedBox(height: 20),

            _buildField("Offer Title", _titleController),
            _buildField("Description", _descriptionController,
                maxLines: 4),
            _buildField("Location", _locationController),

            const SizedBox(height: 16),
            const Text("Offer Category"),
            const SizedBox(height: 10),

            Wrap(
              spacing: 5,
              children: categories.entries.map((entry) {
                final isSelected =
                    _selectedCategory == entry.value;

                return ChoiceChip(
                  label: Text(entry.key),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory =
                          entry.value;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            _buildField("Regular Price",
                _regularPriceController,
                keyboardType: TextInputType.number),

            _buildField("Offer Price",
                _offerPriceController,
                keyboardType: TextInputType.number),

            _buildField("Total Available Offers",
                _totalLimitController,
                keyboardType: TextInputType.number),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  final regularPrice =
                  double.tryParse(_regularPriceController.text.trim());
                  final offerPrice =
                  double.tryParse(_offerPriceController.text.trim());
                  final totalLimit =
                  int.tryParse(_totalLimitController.text.trim());

                  if (regularPrice == null ||
                      offerPrice == null ||
                      totalLimit == null ||
                      _selectedCategory.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Please fill all fields correctly"),
                      ),
                    );
                    return;
                  }

                  await eventService.updateEvent(
                    eventId: widget.event['id'],
                    title: _titleController.text.trim(),
                    description: _descriptionController.text.trim(),
                    location: _locationController.text.trim(),
                    regularPrice: regularPrice,
                    offerPrice: offerPrice,
                    totalLimit: totalLimit,
                    eventType: _selectedCategory,
                    imageFile: kIsWeb
                        ? null
                        : _pickedImage != null
                        ? File(_pickedImage!.path)
                        : null,
                    webImageBytes: kIsWeb ? _webImageBytes : null,
                  );

                  if (!mounted) return;

                  // ✅ Show success message
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Listing updated successfully"),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 1),
                    ),
                  );

                  // ✅ Wait a bit so user can see it
                  await Future.delayed(const Duration(milliseconds: 800));

                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  const Color(0xFF6C2BD9),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(10),
                  ),
                ),
                child:
                const Text("Update Listing"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController controller, {
        int maxLines = 1,
        TextInputType keyboardType =
            TextInputType.text,
      }) {
    return Padding(
      padding:
      const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor:
              const Color(0xFFF6F5FF),
              border: OutlineInputBorder(
                borderRadius:
                BorderRadius.circular(
                    12),
                borderSide:
                BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}