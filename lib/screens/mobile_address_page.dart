import 'package:flutter/material.dart';
import '../api/api.dart';

// Helper function to split street address
Map<String, String> splitStreet(String? streetValue) {
  if (streetValue == null || streetValue.isEmpty) {
    return {"dno": "", "street": ""};
  }
  final parts = streetValue.split(",");
  final dno = parts.isEmpty ? "" : parts[0].trim();
  final street = parts.length <= 1 ? "" : parts.sublist(1).join(",").trim();
  return {"dno": dno, "street": street};
}

class MobileAddressPage extends StatefulWidget {
  static const String routeName = '/account/address';

  const MobileAddressPage({super.key});

  @override
  State<MobileAddressPage> createState() => _MobileAddressPageState();
}

class _MobileAddressPageState extends State<MobileAddressPage> {
  List<dynamic> addresses = [];
  bool isLoading = true;
  String? menuOpenId;

  // Form State
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dnoController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _countryController = TextEditingController(text: 'India');
  String _label = 'HOME';
  bool _isDefault = false;

  Map<String, dynamic>? _editingAddress;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchAddresses();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _dnoController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _fetchAddresses() async {
    setState(() => isLoading = true);
    try {
      final response = await Api.get('/api/customer-address');
      setState(() {
        addresses = response is List ? response : [];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load addresses: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _resetForm() {
    _fullNameController.clear();
    _phoneController.clear();
    _dnoController.clear();
    _streetController.clear();
    _cityController.clear();
    _stateController.clear();
    _pincodeController.clear();
    _countryController.text = 'India';
    _label = 'HOME';
    _isDefault = false;
    _editingAddress = null;
  }

  void _populateForm(Map<String, dynamic> address) {
    final split = splitStreet(address['street']);
    _editingAddress = address;
    _fullNameController.text = address['fullName'] ?? '';
    _phoneController.text = address['phone'] ?? '';
    _dnoController.text = split['dno'] ?? '';
    _streetController.text = split['street'] ?? '';
    _cityController.text = address['city'] ?? '';
    _stateController.text = address['state'] ?? '';
    _pincodeController.text = address['pincode'] ?? '';
    _countryController.text = address['country'] ?? 'India';
    _label = address['label'] ?? 'HOME';
    _isDefault = address['isDefault'] ?? false;
  }

  Future<void> _handleSubmit() async {
    if (_fullNameController.text.isEmpty || _phoneController.text.isEmpty || _streetController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final streetFull = "${_dnoController.text.trim()}, ${_streetController.text.trim()}";
      final body = {
        "fullName": _fullNameController.text.trim(),
        "phone": _phoneController.text.trim(),
        "street": streetFull,
        "city": _cityController.text.trim(),
        "state": _stateController.text.trim(),
        "pincode": _pincodeController.text.trim(),
        "country": _countryController.text.trim(),
        "label": _label,
        "isDefault": _isDefault,
      };

      if (_editingAddress != null) {
        await Api.put('/api/customer-address/${_editingAddress!['_id']}', body);
      } else {
        await Api.post('/api/customer-address', body);
      }

      if (mounted) {
        Navigator.pop(context);
        _fetchAddresses();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_editingAddress != null ? 'Address updated' : 'Address added')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save address: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleDelete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Address'),
        content: const Text('Are you sure you want to delete this address?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await Api.delete('/api/customer-address/$id');
        _fetchAddresses();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  Future<void> _handleSetDefault(String id) async {
    try {
      await Api.put('/api/customer-address/$id/set-default', {});
      _fetchAddresses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to set default: $e')),
        );
      }
    }
  }

  void _showFormModal([Map<String, dynamic>? address]) {
    if (address != null) {
      _populateForm(address);
    } else {
      _resetForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _editingAddress != null ? 'Edit Address' : 'Add New Address',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                const SizedBox(height: 10),
                _buildTextField(_fullNameController, 'Full Name *', Icons.person),
                _buildTextField(_phoneController, 'Phone Number *', Icons.phone, keyboardType: TextInputType.phone),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_dnoController, 'Door No *', Icons.home)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Label", style: TextStyle(fontSize: 12, color: Colors.grey)),
                          DropdownButton<String>(
                            value: _label,
                            isExpanded: true,
                            items: ['HOME', 'OFFICE', 'OTHER'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (val) => setModalState(() => _label = val!),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                _buildTextField(_streetController, 'Street Address *', Icons.location_on),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_cityController, 'City *', Icons.business)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildTextField(_stateController, 'State *', null)),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_pincodeController, 'Pincode *', null)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildTextField(_countryController, 'Country *', Icons.public)),
                  ],
                ),
                CheckboxListTile(
                  title: const Text("Set as default address", style: TextStyle(fontSize: 14)),
                  value: _isDefault,
                  onChanged: (val) => setModalState(() => _isDefault = val!),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _isSubmitting 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : Text(_editingAddress != null ? 'Update Address' : 'Save Address', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData? icon, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon != null ? Icon(icon, size: 20) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: const Text("Addresses", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => _showFormModal(),
            child: const Text("+ ADD NEW", style: TextStyle(color: Color(0xFF9C27B0), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Static Search Bar
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const TextField(
                      readOnly: true,
                      decoration: InputDecoration(
                        icon: Icon(Icons.search, color: Colors.grey),
                        hintText: "Search for an address",
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text("Saved Addresses", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (addresses.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 100),
                        child: Column(
                          children: [
                            Icon(Icons.location_on, size: 64, color: Colors.grey),
                            Text("No addresses yet", style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.bold)),
                            Text("Add your first delivery address to get started", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                    )
                  else
                    ...addresses.map((addr) => _buildAddressCard(addr)),

                  const SizedBox(height: 24),
                  // Bottom Link
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.location_on, color: Colors.black54)),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Use current location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              Text("Add your address later", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildAddressCard(Map<String, dynamic> address) {
    final String label = (address['label'] ?? 'HOME').toString().toUpperCase();
    final bool isDefault = address['isDefault'] ?? false;
    IconData iconData = Icons.location_on;
    if (label == 'HOME') iconData = Icons.home;
    if (label == 'OFFICE') iconData = Icons.business;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
            child: Icon(iconData, color: Colors.grey.shade400, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                    if (isDefault)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                        child: const Text("SELECTED", style: TextStyle(color: Colors.blue, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  "${address['street']}, ${address['city']}, ${address['state']} ${address['pincode']}, ${address['country']}",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12, height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!isDefault)
                  GestureDetector(
                    onTap: () => _handleSetDefault(address['_id']),
                    child: const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text("Set as default", style: TextStyle(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'edit') {
                _showFormModal(address);
              } else if (val == 'delete') {
                _handleDelete(address['_id']);
              }
            },
            icon: const Icon(Icons.more_vert, color: Colors.grey),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text("Edit")])),
              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))])),
            ],
          ),
        ],
      ),
    );
  }
}
