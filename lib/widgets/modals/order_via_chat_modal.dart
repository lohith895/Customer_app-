import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'dart:io';
import '../../api/api.dart';
import '../../screens/mobile_address_page.dart';

class OrderViaChatModal extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  final String? ownerId;

  const OrderViaChatModal({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    this.ownerId,
  });

  @override
  State<OrderViaChatModal> createState() => _OrderViaChatModalState();
}

class _OrderViaChatModalState extends State<OrderViaChatModal> {
  String orderType = 'Delivery';
  String paymentMethod = 'Pay on delivery';
  String? selectedAddressId;
  List<dynamic> addresses = [];
  bool isLoadingAddresses = true;
  final TextEditingController _descriptionController = TextEditingController();
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchAddresses();
  }

  Future<void> _fetchAddresses() async {
    if (!mounted) return;
    setState(() => isLoadingAddresses = true);
    try {
      final response = await Api.get('/api/customer-address');
      if (mounted) {
        setState(() {
          addresses = response is List ? response : [];
          if (addresses.isNotEmpty) {
            final defaultAddr = addresses.firstWhere(
              (a) => a['isDefault'] == true,
              orElse: () => addresses[0],
            );
            selectedAddressId = defaultAddr['_id'];
          }
          isLoadingAddresses = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoadingAddresses = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_selectedImages.length >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maximum 2 images allowed")),
      );
      return;
    }
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1000,
      );
      if (image != null) {
        setState(() {
          _selectedImages.add(File(image.path));
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> _submitRequest() async {
    if (orderType == 'Delivery' && selectedAddressId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a delivery address")),
      );
      return;
    }

    if (_descriptionController.text.trim().isEmpty && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please provide a description or an image")),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final body = {
        'receiverId': widget.ownerId ?? widget.restaurantId,
        'text': _descriptionController.text.trim(),
        'orderType': orderType,
        'addressId': selectedAddressId ?? '',
        'paymentMethod': paymentMethod,
      };

      await Api.postMultipart('/api/customer-requests', body, _selectedImages);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Request submitted successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to submit request: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
          maxWidth: 500,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sticky Header
            _buildHeader(),
            
            // Scrollable Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    
                    // Order Type
                    _buildSectionTitle("Order Type *"),
                    const SizedBox(height: 8),
                    RadioGroup<String>(
                      groupValue: orderType,
                      onChanged: (v) => setState(() => orderType = v!),
                      child: Row(
                        children: [
                          _buildRadioButton("Delivery"),
                          const SizedBox(width: 20),
                          _buildRadioButton("Pick-up"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Delivery Address
                    if (orderType == 'Delivery') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle("Delivery Address *"),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.pushNamed(context, MobileAddressPage.routeName);
                              _fetchAddresses();
                            },
                            child: const Text("Change", style: TextStyle(color: Color(0xFFF97316), fontWeight: FontWeight.w900, fontSize: 15)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Change the selected address or add a new one from the Addresses page.",
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      if (isLoadingAddresses)
                        const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFFF97316))))
                      else if (addresses.isEmpty)
                        _buildEmptyAddress()
                      else
                        RadioGroup<String?>(
                          groupValue: selectedAddressId,
                          onChanged: (v) => setState(() => selectedAddressId = v),
                          child: Column(
                            children: addresses.map((addr) => _buildAddressItem(addr)).toList(),
                          ),
                        ),
                    const SizedBox(height: 20),
                    ],

                    // Payment Method
                    _buildSectionTitle("Payment Method *"),
                    const SizedBox(height: 12),
                    RadioGroup<String>(
                      groupValue: paymentMethod,
                      onChanged: (v) => setState(() => paymentMethod = v!),
                      child: _buildPaymentBox(),
                    ),
                    const SizedBox(height: 20),

                    // Description
                    _buildSectionTitle("Describe what you need"),
                    const SizedBox(height: 12),
                    _buildDescriptionBox(),
                    const SizedBox(height: 8),
                    _buildImageInfo(),
                    
                    if (_selectedImages.isNotEmpty) _buildImagePreview(),
                  ],
                ),
              ),
            ),

            // Sticky Footer
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Order via Chat",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(LucideIcons.x, color: Color(0xFF64748B), size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF334155), fontSize: 15),
    );
  }

  Widget _buildRadioButton(String label) {
    return GestureDetector(
      onTap: () {
        // Find the RadioGroup and trigger its onChanged
        // But wait, the RadioGroup will handle it if the Radio is clicked.
        // For Row/Text clicks, we still need to handle it or let Radio handle it.
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Radio<String>(
              value: label,
              activeColor: const Color(0xFF2563EB),
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF64748B),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressItem(dynamic addr) {
    return GestureDetector(
      onTap: () => setState(() => selectedAddressId = addr['_id']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: (selectedAddressId == addr['_id']) ? const Color(0xFF2563EB).withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
            width: (selectedAddressId == addr['_id']) ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: (selectedAddressId == addr['_id']) ? [BoxShadow(color: const Color(0xFF2563EB).withValues(alpha: 0.05), blurRadius: 10)] : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Radio<String>(
                value: addr['_id'],
                activeColor: const Color(0xFF2563EB),
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    addr['label'] ?? addr['fullName'] ?? "Address",
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${addr['addressLine1'] ?? addr['street'] ?? ""}, ${addr['city'] ?? ""}, ${addr['state'] ?? ""} ${addr['pinCode'] ?? ""}",
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Radio<String>(
            value: "Pay on delivery",
            activeColor: Color(0xFF2563EB),
            visualDensity: VisualDensity.compact,
          ),
          SizedBox(width: 8),
          Text(
            "Pay on delivery",
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionBox() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            onChanged: (v) => setState(() {}),
            decoration: const InputDecoration(
              hintText: "Type your order",
              hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 15),
              contentPadding: EdgeInsets.all(16),
              border: InputBorder.none,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 16, 12),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(LucideIcons.image, color: Color(0xFF64748B), size: 22),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
                IconButton(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(LucideIcons.camera, color: Color(0xFF64748B), size: 22),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
                const Spacer(),
                Text(
                  "${_descriptionController.text.length}/500",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageInfo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text("Up to 2 images", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
        if (_selectedImages.isNotEmpty)
          Text("${_selectedImages.length}/2 images", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
      ],
    );
  }

  Widget _buildImagePreview() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _selectedImages.length,
          itemBuilder: (context, index) {
            return Stack(
              children: [
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    image: DecorationImage(
                      image: FileImage(_selectedImages[index]),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedImages.removeAt(index)),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.close, size: 12, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
              ),
              child: const Text("Cancel", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w900, fontSize: 15)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: (isSubmitting) ? null : _submitRequest,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: isSubmitting
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.send, size: 18),
                      SizedBox(width: 8),
                      Text("Submit Request", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAddress() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
      ),
      child: Column(
        children: [
          const Icon(LucideIcons.mapPin, color: Color(0xFF94A3B8), size: 32),
          const SizedBox(height: 12),
          const Text("No addresses found", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              await Navigator.pushNamed(context, MobileAddressPage.routeName);
              _fetchAddresses();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Add Address", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
