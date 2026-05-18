import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'dart:async';

import '../api/api.dart';
import '../context/cart_context.dart';
import '../context/auth_context.dart';
import '../models/customer_address.dart';
import '../utils/checkout_utils.dart';
import '../utils/image_utils.dart';

class MobileCheckoutPage extends StatefulWidget {
  static const String routeName = '/checkout';

  const MobileCheckoutPage({super.key});

  @override
  State<MobileCheckoutPage> createState() => _MobileCheckoutPageState();
}

class _MobileCheckoutPageState extends State<MobileCheckoutPage> {
  final ScrollController _scrollController = ScrollController();
  late io.Socket socket;

  // --- State Variables ---
  bool _isLoading = true;
  bool _isProcessing = false;
  bool _locating = false;
  bool _showStickyBar = false;
  bool _selectingOnMap = false;

  List<CustomerAddress> _addresses = [];
  CustomerAddress? _selectedAddress;
  Map<String, dynamic>? _calculatedCharges;

  String _orderType = "delivery";
  String? _selectedPaymentMode;
  final String _orderNotes = "";
  String _pickupPhone = "";
  String? _updatingCartItemId;

  String? _normalizeId(dynamic val) {
    if (val == null) return null;
    if (val is String) return val == "[object Object]" ? null : val;
    if (val is Map) {
      return (val['_id'] ?? val['id'] ?? val['\$oid'])?.toString();
    }
    return val.toString();
  }

  // --- Modals State ---
  CustomerAddress? _editingAddress;
  
  // --- Form & Map State ---
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    'fullName': TextEditingController(),
    'phone': TextEditingController(),
    'dno': TextEditingController(),
    'street': TextEditingController(),
    'city': TextEditingController(),
    'state': TextEditingController(),
    'pincode': TextEditingController(),
    'country': TextEditingController(text: 'India'),
  };

  // Map state
  LatLng? _mapCenter;
  @override
  void initState() {
    super.initState();
    _initSocket();
    _scrollController.addListener(_onScroll);
    _initializeCheckout();
  }

  void _initSocket() {
    socket = io.io(Api.baseUrl, io.OptionBuilder()
      .setTransports(['websocket'])
      .enableForceNew()
      .build());
    socket.connect();
  }

  void _onScroll() {
    if (_scrollController.offset > 120 && !_showStickyBar) {
      setState(() => _showStickyBar = true);
    } else if (_scrollController.offset <= 120 && _showStickyBar) {
      setState(() => _showStickyBar = false);
    }
  }

  Future<void> _initializeCheckout() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthContext>(context, listen: false);
    if (auth.user == null) {
      if (mounted) Navigator.of(context).pushReplacementNamed('/login');
      return;
    }

    try {
      await Future.wait([_fetchAddresses()]);
      
      if (mounted) {
        final cartContext = Provider.of<CartContext>(context, listen: false);
        if (cartContext.carts.isEmpty) {
          setState(() => _isLoading = false);
          return;
        }
        final cart = cartContext.carts[0];
        
        if (cart != null) {
          _orderType = (cart['serviceType'] == 'pickup' || cart['serviceType'] == 'both') ? 'delivery' : 'delivery';
          final modes = cart['paymentModesAccepted'] as List? ?? [];
          if (modes.isNotEmpty) _selectedPaymentMode = modes.first.toString();
        }

        if (auth.user?['phone'] != null) {
          _pickupPhone = auth.user!['phone'].toString().replaceFirst(RegExp(r'^\+91'), '');
        }

        await _calculateCharges();
      }
    } catch (e) {
      debugPrint("Checkout initialization failed: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAddresses() async {
    try {
      final res = await Api.get('/api/customer-address');
      if (res != null && res is List) {
        final addrs = res.map((e) => CustomerAddress.fromJson(e)).toList();
        setState(() {
          _addresses = addrs;
          _selectedAddress = addrs.isNotEmpty ? addrs.firstWhere((a) => a.isDefault, orElse: () => addrs[0]) : null;
        });
      }
    } catch (_) {}
  }


  Future<void> _calculateCharges() async {
    final cartContext = Provider.of<CartContext>(context, listen: false);
    final cart = cartContext.carts.isNotEmpty ? cartContext.carts[0] : null;
    if (cart == null) return;

    try {
      final subtotal = cartContext.totalAmount;
      final distance = 5.0; // Mock distance logic
      final weight = (cart['items'] as List? ?? []).length * 0.5;

      // Parallel settings & evaluation calls
      final results = await Future.wait([
        Api.post('/api/settings/calculate-checkout', {
          "orderAmount": subtotal, "distance": distance, "weight": weight,
          "category": cart['category'] ?? "restaurant", "orderType": _orderType,
        }),
        Api.post('/api/cart-offers/evaluate', {
          "businessId": cart['restaurantId'], "subtotal": subtotal, "deliveryCharge": 30.0,
        }),
      ]);

      setState(() {
        final settings = results[0]?['data'];
        final eval = results[1]?['data'];
        
        final baseDelivery = (settings?['deliveryCharge'] ?? 30.0).toDouble();
        final discount = (eval?['discountAmount'] ?? 0.0).toDouble();
        final deliveryAfterOffer = (eval?['deliveryAfterOffer'] ?? baseDelivery).toDouble();
        
        _calculatedCharges = {
          "subtotalAmount": subtotal,
          "discountAmount": discount,
          "deliveryCharge": _orderType == "delivery" ? deliveryAfterOffer : 0.0,
          "totalAmount": (subtotal - discount) + (_orderType == "delivery" ? deliveryAfterOffer : 0.0),
        };
      });
    } finally {
    }
  }

  Future<void> _placeOrder() async {
    setState(() => _isProcessing = true);
    final cartContext = Provider.of<CartContext>(context, listen: false);
    final auth = Provider.of<AuthContext>(context, listen: false);
    final cart = cartContext.carts[0];

    try {
      final orderItems = (cart['items'] as List).map((i) {
        final currency = CheckoutUtils.getItemCurrency(i, cart);
        // FULL React Item Normalization Logic
        return {
          "itemId": i['itemId'], "name": i['name'], "quantity": i['quantity'],
          "totalPrice": i['totalPrice'], "currency": currency,
          "photos": i['photos'] ?? [], "loose": i['loose'] ?? false,
          "unit": i['unit'], "unitValue": i['unitValue'],
        };
      }).toList();

      final payload = {
        "items": orderItems,
        "subtotalAmount": _calculatedCharges?['subtotalAmount'],
        "deliveryCharge": _calculatedCharges?['deliveryCharge'],
        "totalAmount": _calculatedCharges?['totalAmount'],
        "orderType": _orderType,
        "restaurantId": cart['restaurantId'],
        "paymentMethod": _selectedPaymentMode,
        "customerName": auth.user?['username'] ?? "Customer",
        "businessId": cart['restaurantId'],
        "orderNotes": _orderNotes,
      };

      if (_orderType == "delivery") {
        if (CheckoutUtils.isCurrentLocationAddress(_selectedAddress)) {
          payload["customerAddressData"] = CheckoutUtils.buildCustomerAddressPayload(_selectedAddress, auth.user);
        } else {
          payload["addressId"] = _selectedAddress?.id;
        }
      } else {
        payload["pickupPhoneNumber"] = _pickupPhone;
      }

      final res = await Api.post('/api/orders/place-order', payload);
      if (res != null && res['order'] != null) {
        socket.emit("newOrder", res['order']);
        await cartContext.clearCart();
        if (mounted) Navigator.of(context).pushNamed('/ordersuccess/${res['order']['_id']}');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // --- Modal Launchers ---
  void _openAddressSelection() {
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (c) => _buildAddressPicker());
  }

  void _openAddressForm([CustomerAddress? existing]) {
    _editingAddress = existing;
    if (existing != null) {
      final split = CheckoutUtils.splitStreet(existing.street);
      _controllers['fullName']!.text = existing.fullName ?? "";
      _controllers['phone']!.text = existing.phone ?? "";
      _controllers['dno']!.text = split['dno'] ?? "";
      _controllers['street']!.text = split['street'] ?? "";
      _controllers['city']!.text = existing.city ?? "";
      _controllers['state']!.text = existing.state ?? "";
      _controllers['pincode']!.text = existing.pincode ?? "";
    } else {
      for (var c in _controllers.values) {
        if (c != _controllers['country']) c.clear();
      }
    }
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (c) => _buildAddressForm());
  }
  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const _CheckoutSkeleton();
    final cartContext = Provider.of<CartContext>(context);
    if (cartContext.carts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Cart")),
        body: const Center(child: Text("Your cart is empty")),
      );
    }
    final cart = cartContext.carts[0];
    final currency = CheckoutUtils.getItemCurrency(null, cart);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildStickyNavbar(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildSectionCard(
                      child: Column(
                        children: [
                          const Text("Checkout", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
                          const SizedBox(height: 4),
                          Text(
                            cart['restaurantName'] ?? "",
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildAddressSection(),
                    const SizedBox(height: 12),
                    _buildCouponSection(currency),
                    const SizedBox(height: 12),
                    _buildCartItems(currency),
                    const SizedBox(height: 12),
                    _buildBillDetails(currency),
                    const SizedBox(height: 12),
                    _buildDeliveryInstructions(),
                    const SizedBox(height: 180),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
      bottomSheet: _buildBottomBar(currency),
    );
  }

  Widget _buildStickyNavbar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [if (_showStickyBar) BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF1E293B)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF97316), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.camera, size: 18, color: Color(0xFF64748B)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "Search products, stores...",
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const Icon(LucideIcons.mic, size: 18, color: Color(0xFF64748B)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF97316),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(LucideIcons.search, size: 18, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(LucideIcons.heart, size: 22, color: Color(0xFF1E293B)),
              const SizedBox(width: 12),
              const Icon(LucideIcons.bell, size: 22, color: Color(0xFF1E293B)),
              const SizedBox(width: 12),
              const Icon(LucideIcons.moreVertical, size: 22, color: Color(0xFF1E293B)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildNavTab("All Products", true),
              const SizedBox(width: 24),
              _buildNavTab("All Stores", false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavTab(String label, bool isActive) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: isActive ? const Color(0xFFF97316) : const Color(0xFF64748B),
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 3,
          width: 60,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFF97316) : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildAddressSection() {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "DELIVERY ADDRESS",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.5),
              ),
              GestureDetector(
                onTap: _openAddressSelection,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: const Text("Change", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_orderType == "delivery") ...[
            Text(_selectedAddress?.fullName ?? "Select Address", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
            const SizedBox(height: 6),
            Text(_selectedAddress?.fullStreetAddress ?? "", style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4), maxLines: 2),
          ] else ...[
            const Text("Pickup Active", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
            const SizedBox(height: 6),
            const Text("Collect from store address.", style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              _typeBtn("delivery", "Delivery", "At your doorstep"),
              const SizedBox(width: 12),
              _typeBtn("pickup", "Pickup", "Collect from store"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _typeBtn(String type, String label, String sub) {
    final active = _orderType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() { _orderType = type; _calculateCharges(); }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF112015) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [if (active) BoxShadow(color: const Color(0xFF112015).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: active ? Colors.white : const Color(0xFF1E293B), fontSize: 15, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                style: TextStyle(color: active ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCouponSection(String currency) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.pink.shade50, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(LucideIcons.tag, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Save more with promo",
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.pink.shade100),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text("Apply", style: TextStyle(color: Colors.pink, fontWeight: FontWeight.w900, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItems(String currency) {
    final cartContext = Provider.of<CartContext>(context);
    final cart = cartContext.carts[0];
    final items = (cart is Map && cart['items'] is List) ? (cart['items'] as List) : [];
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Items in your cart", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text("${items.length} item(s)", style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                ],
              ),
              const Text("Manage here", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 20),
          ...items.map((i) => _itemCard(i, currency)),
          const SizedBox(height: 12),
          Center(
            child: GestureDetector(
              onTap: () async {
                await cartContext.clearCart();
                // The UI will handle the empty cart state via build()
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "Clear from cart",
                  style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w900, fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemCard(dynamic i, String currency) {
    final cartContext = Provider.of<CartContext>(context, listen: false);
    final String cartItemId = _normalizeId(i['_id'] ?? i['cartItemId']) ?? "";
    
    if (cartItemId.isEmpty) return const SizedBox.shrink();
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0, left: 0,
            child: GestureDetector(
              onTap: () async {
                await cartContext.removeLineItem(cartItemId);
                await _calculateCharges();
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Icon(Icons.close, size: 12, color: Color(0xFF64748B)),
              ),
            ),
          ),
          Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ImageUtils.buildImage(
                      (i['photos'] as List?)?.isNotEmpty == true ? i['photos'][0] : null,
                      height: 64, width: 64, fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i['name'] ?? "", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)), maxLines: 1),
                        const SizedBox(height: 4),
                        Text(
                          i['loose'] == true 
                            ? CheckoutUtils.getQuantityLabel(((i['unitValue'] ?? i['quantityValue'] ?? 0) as num).toInt(), i['unit'])
                            : "Qty ${i['quantity']}", 
                          style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)
                        ),
                        if (i['loose'] == true)
                          Text("(1 PCS)", style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Row(
                          children: [
                            _qtyBtn(Icons.remove, const Color(0xFFF1F5F9), const Color(0xFF64748B), () {
                              if (_updatingCartItemId != null) return;
                              final q = int.tryParse(i['quantity']?.toString() ?? "1") ?? 1;
                              setState(() => _updatingCartItemId = cartItemId);
                              Future(() async {
                                try {
                                  if (q > 1) {
                                    await cartContext.updateQuantity(cartItemId, q - 1);
                                  } else {
                                    await cartContext.removeLineItem(cartItemId);
                                  }
                                  await _calculateCharges();
                                } finally {
                                  if (mounted) setState(() => _updatingCartItemId = null);
                                }
                              });
                            }),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: _updatingCartItemId == cartItemId
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF97316)))
                                : Text("${i['quantity']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                            ),
                            _qtyBtn(Icons.add, const Color(0xFF22C55E), Colors.white, () {
                              if (_updatingCartItemId != null) return;
                              final q = int.tryParse(i['quantity']?.toString() ?? "1") ?? 1;
                              setState(() => _updatingCartItemId = cartItemId);
                              Future(() async {
                                try {
                                  await cartContext.updateQuantity(cartItemId, q + 1);
                                  await _calculateCharges();
                                } finally {
                                  if (mounted) setState(() => _updatingCartItemId = null);
                                }
                              });
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        CheckoutUtils.formatCurrency((double.tryParse(i['unitPrice']?.toString() ?? i['totalPrice']?.toString() ?? "0") ?? 0.0) * (i['quantity'] ?? 1), currency),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: Color(0xFFF1F5F9)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(width: 24),
                  const Icon(LucideIcons.bookmark, size: 14, color: Color(0xFF64748B)),
                  const SizedBox(width: 8),
                  const Text("Save for later", style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, Color bg, Color ic, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: ic),
      ),
    );
  }

  Widget _buildBillDetails(String currency) {
    final charges = _calculatedCharges;
    return _buildSectionCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Bill details", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(20)),
                child: const Text("No extra savings", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF166534))),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _billR("Item total", CheckoutUtils.formatCurrency(charges?['subtotalAmount'], currency)),
          _billR("Delivery charges", CheckoutUtils.formatCurrency(charges?['deliveryCharge'], currency), green: charges?['deliveryCharge'] == 0),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Grand total", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
              Text(
                CheckoutUtils.formatCurrency(charges?['totalAmount'], currency),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _billR(String l, String v, {bool bold = false, bool green = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w500, color: const Color(0xFF64748B))),
          Text(
            v,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: green ? const Color(0xFF166534) : const Color(0xFF0F172A)),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInstructions() {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Delivery Instructions", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
              const Text("Leave at Door", style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 100,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: const TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Add gate code, floor, or delivery note",
                hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(String currency) {
    final charges = _calculatedCharges;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _paymentSelector(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedPaymentMode ?? "Cash on Delivery",
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CheckoutUtils.formatCurrency(charges?['totalAmount'], currency),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _placeOrder,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 8))],
                  ),
                  child: Text(
                    _isProcessing ? "..." : "Pay ${CheckoutUtils.formatCurrency(charges?['totalAmount'], currency)}",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Payment", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(20)),
              child: const Text("2 mode(s)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _paymentRow("Cash on Delivery", "Pay when the order reaches you", LucideIcons.banknote),
        const SizedBox(height: 12),
        _paymentRow("Pay Online", "UPI, cards and net banking supported", LucideIcons.creditCard),
      ],
    );
  }

  Widget _paymentRow(String mode, String sub, IconData icon) {
    final active = _selectedPaymentMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMode = mode),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFF7ED) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: active ? const Color(0xFFFB923C) : const Color(0xFFF1F5F9), width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: active ? const Color(0xFF3B82F6) : const Color(0xFFCBD5E1), width: 2),
              ),
              child: active
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(color: Color(0xFF3B82F6), shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mode, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E293B))),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Modal Content ---
  Widget _buildAddressPicker() {
    return Container(
      padding: const EdgeInsets.all(20), height: MediaQuery.of(context).size.height * 0.75,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Select Delivery Address", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        ListTile(
          onTap: _resolveAndPickCurrentLoc,
          leading: const Icon(Icons.my_location, color: Colors.blue),
          title: const Text("Use Current Location", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 13)),
          trailing: _locating ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)) : null,
        ),
        const Divider(),
        Expanded(child: ListView.builder(itemCount: _addresses.length, itemBuilder: (c, idx) {
          final a = _addresses[idx];
          return ListTile(
            onTap: () { 
              setState(() => _selectedAddress = a); 
              Navigator.pop(context);
              _calculateCharges();
            },
            title: Text(a.fullName ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(a.fullStreetAddress, style: const TextStyle(fontSize: 11), maxLines: 2),
            trailing: IconButton(icon: const Icon(Icons.edit, size: 16), onPressed: () => _openAddressForm(a)),
          );
        })),
        ElevatedButton(onPressed: () => _openAddressForm(), child: const Text("Add New Address"))
      ]),
    );
  }

  Future<void> _resolveAndPickCurrentLoc() async {
    setState(() => _locating = true);
    final res = await CheckoutUtils.resolveCurrentLocationAddress(Provider.of<AuthContext>(context, listen: false).user);
    setState(() { 
      _locating = false; 
      if (res != null) { 
        _selectedAddress = res; 
        Navigator.pop(context); 
        _calculateCharges();
      } 
    });
  }

  Widget _buildAddressForm() {
    return StatefulBuilder(builder: (context, setModalState) {
      if (_selectingOnMap) return _buildMapPicker(setModalState);
      return Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom), child: Container(
        padding: const EdgeInsets.all(20), height: MediaQuery.of(context).size.height * 0.75,
        child: Form(key: _formKey, child: SingleChildScrollView(child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(_editingAddress != null ? "Edit Address" : "New Address", style: const TextStyle(fontWeight: FontWeight.bold)),
            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
          ]),
          _fld('fullName', 'Full Name'),
          _fld('phone', 'Phone Number'),
          _fld('dno', 'Door/Flat No'),
          _fld('street', 'Street Address'),
          _fld('city', 'City'),
          _fld('pincode', 'Pincode'),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: () => setModalState(() => _selectingOnMap = true), child: const Text("Select on Map")),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _saveAddress, child: const Text("Save Address")),
        ]))),
      ));
    });
  }

  Widget _fld(String key, String label) {
    return TextFormField(controller: _controllers[key], decoration: InputDecoration(labelText: label, labelStyle: const TextStyle(fontSize: 12)));
  }

  Widget _buildMapPicker(StateSetter setModalState) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(children: [
        Expanded(child: Stack(children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _mapCenter ?? const LatLng(16.5, 80.6), zoom: 15),
          ),
          const Center(child: Icon(Icons.location_on, color: Colors.red, size: 40)),
        ])),
        Container(padding: const EdgeInsets.all(16), child: ElevatedButton(onPressed: () => setModalState(() => _selectingOnMap = false), child: const Text("Confirm Location"))),
      ]),
    );
  }

  void _saveAddress() {
    // Porting React logic for API call and refreshing list
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mock Save: Success")));
    Navigator.pop(context);
  }
}

class _CheckoutSkeleton extends StatelessWidget {
  const _CheckoutSkeleton();

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.white, body: Shimmer.fromColors(baseColor: Colors.grey[300]!, highlightColor: Colors.grey[100]!, child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
      Container(height: 60, width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12))),
      const SizedBox(height: 12),
      Container(height: 150, width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24))),
      const SizedBox(height: 12),
      Container(height: 100, width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24))),
    ]))));
  }
}
