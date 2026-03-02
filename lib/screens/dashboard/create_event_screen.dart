import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:travelink/services/event_service.dart' show EventService;

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _regularPriceController = TextEditingController();
  final _offerPriceController = TextEditingController();
  final _locationController = TextEditingController();
  final _totalLimitController = TextEditingController();

  final eventService = EventService();

  String _selectedCategory = 'travel_agency';

  XFile? _pickedImage;
  Uint8List? _webImageBytes;

  final categories = const {
    'Travel': 'travel_agency',
    'Guide': 'hotel_booking',
    'Tickets': 'flight_booking',
    'Car Rental': 'car_rental',
  };

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);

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
    if (_pickedImage == null) return null;

    if (kIsWeb) {
      return MemoryImage(_webImageBytes!);
    } else {
      return FileImage(File(_pickedImage!.path));
    }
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
        leading: const BackButton(),
        title: const Text("Create New Listing"),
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
                  border: Border.all(color: Colors.grey.shade400),
                  image: imageProvider != null
                      ? DecorationImage(
                    image: imageProvider,
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: imageProvider == null
                    ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.camera_alt_outlined, size: 32),
                      SizedBox(height: 6),
                      Text("Tap to upload image"),
                    ],
                  ),
                )
                    : null,
              ),
            ),

            const SizedBox(height: 20),
            const Text("Offer Title"),
            const SizedBox(height: 6),
            _inputField(_titleController),

            const SizedBox(height: 16),
            const Text("Description"),
            const SizedBox(height: 6),
            _inputField(_descriptionController, maxLines: 4),

            const SizedBox(height: 16),
            const Text("Location"),
            const SizedBox(height: 6),
            _inputField(_locationController),

            const SizedBox(height: 16),
            const Text("Offer Category"),
            const SizedBox(height: 10),

            Wrap(
              spacing: 5,
              children: categories.entries.map((entry) {
                final isSelected = _selectedCategory == entry.value;
                return ChoiceChip(
                  label: Text(entry.key),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = entry.value;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            const Text("Regular Price"),
            const SizedBox(height: 6),
            _inputField(
              _regularPriceController,
              keyboardType: TextInputType.number,
              prefix: const Text("\$ "),
            ),

            const SizedBox(height: 16),
            const Text("Offer Price (Optional)"),
            const SizedBox(height: 6),
            _inputField(
              _offerPriceController,
              keyboardType: TextInputType.number,
              prefix: const Text("\$ "),
            ),

            const SizedBox(height: 16),
            const Text("Total Available Offers"),
            const SizedBox(height: 6),
            _inputField(
              _totalLimitController,
              keyboardType: TextInputType.number,
            ),

            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  try {
                    if (_pickedImage == null ||
                        _titleController.text.isEmpty ||
                        _descriptionController.text.isEmpty ||
                        _locationController.text.isEmpty ||
                        _regularPriceController.text.isEmpty ||
                        _offerPriceController.text.isEmpty ||
                        _totalLimitController.text.isEmpty
                    ) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                          Text("Please fill all required fields"),
                        ),
                      );
                      return;
                    }

                    final regularPrice = double.tryParse(
                        _regularPriceController.text.trim());

                    final offerPrice = double.tryParse(
                        _offerPriceController.text.trim());

                    if (regularPrice == null ||
                        regularPrice <= 0) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                              "Enter valid regular price"),
                        ),
                      );
                      return;
                    }

                    if (offerPrice == null ||
                        offerPrice <= 0 || offerPrice > regularPrice) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                              "Enter valid offer price"),
                        ),
                      );
                      return;
                    } else if (offerPrice > regularPrice){
                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                              "Offer price must be less than regular price"),
                        ),
                      );
                      return;
                    }
                    final totalLimit = int.tryParse(_totalLimitController.text.trim());

                    if (totalLimit == null || totalLimit <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Enter valid total available offers"),
                        ),
                      );
                      return;
                    }

                    final businessId = await eventService.getBusinessId();

                    await eventService.createEvent(
                      businessId: businessId,
                      title: _titleController.text.trim(),
                      description: _descriptionController.text.trim(),
                      location: _locationController.text.trim(),
                      regularPrice: regularPrice,
                      offerPrice: offerPrice,
                      totalLimit: totalLimit,
                      eventType: _selectedCategory,
                      imageFile: kIsWeb
                          ? null
                          : File(_pickedImage!.path),
                      webImageBytes:
                      kIsWeb ? _webImageBytes : null,
                    );

                    if (!mounted) return;

                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content: Text(
                            "Event created successfully"),
                      ),
                    );

                    Navigator.pop(context);

                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  const Color(0xFF6C2BD9),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  "Submit Listing",
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _inputField(
      TextEditingController controller, {
        int maxLines = 1,
        TextInputType keyboardType =
            TextInputType.text,
        Widget? prefix,
      }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        prefixIcon: prefix,
        filled: true,
        fillColor: const Color(0xFFF6F5FF),
        border: OutlineInputBorder(
          borderRadius:
          BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}