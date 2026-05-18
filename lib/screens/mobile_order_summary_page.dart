import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api/api.dart';
import '../context/cart_context.dart';
import '../widgets/mobile_navbar.dart';
import '../utils/image_utils.dart';

class MobileOrderSummaryPage extends StatefulWidget {
  static const routeName = '/account/order-summary';
  final String orderId;

  const MobileOrderSummaryPage({super.key, required this.orderId});

  @override
  State<MobileOrderSummaryPage> createState() => _MobileOrderSummaryPageState();
}

class _MobileOrderSummaryPageState extends State<MobileOrderSummaryPage> {
  Map<String, dynamic>? order;
  Map<String, dynamic>? invoice;
  bool loading = true;
  bool invoiceLoading = false;
  bool buyAgainLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchOrder();
  }

  // --- Helper Functions ---

  double _asNum(dynamic v, [double d = 0.0]) {
    if (v == null) return d;
    if (v is num) return v.toDouble();
    final n = double.tryParse(v.toString());
    return n ?? d;
  }

  String _toLower(dynamic s) => (s ?? "").toString().trim().toLowerCase();

  String _formatCurrency(dynamic amount, [String currency = "INR"]) {
    final value = _asNum(amount).round();
    if (currency == "USD") return "\$$value";
    return "₹$value";
  }

  String _formatDateTime(dynamic value) {
    if (value == null) return "-";
    try {
      final date = DateTime.parse(value.toString());
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return "-";
    }
  }

  String _formatStatusText(String? status) {
    final normalized = (status ?? "").trim().toUpperCase();
    if (normalized == "ORDER_DELIVERED") return "Delivered";
    if (normalized == "OUT_FOR_DELIVERY") return "On the way";
    if (normalized == "ORDER_PLACED") return "Order placed";
    if (normalized == "ACCEPTED") return "Preparing";
    if (normalized == "ORDER_DELIVERY_READY") return "Ready";
    if (normalized == "CANCELLED") return "Cancelled";
    
    return normalized.replaceAll("_", " ").toLowerCase().split(' ').map((s) {
      if (s.isEmpty) return "";
      return s[0].toUpperCase() + s.substring(1);
    }).join(' ');
  }

  String _buildEtaText(Map<String, dynamic>? order) {
    final statusText = _formatStatusText(order?['status']);
    final rawEta = order?['eta'] ??
        order?['estimatedDeliveryTime'] ??
        order?['estimatedTime'] ??
        order?['estimatedArrivalTime'] ??
        order?['deliveryTime'];

    if (rawEta != null) {
      return "$statusText in ${rawEta.toString().replaceAll("minutes", "mins").replaceAll("minute", "min")}";
    }
    if ((order?['status'] ?? "").toString().toUpperCase() == "ORDER_DELIVERED") return "Delivered";
    return "$statusText Successfully";
  }

  bool _isOfferItem(Map<String, dynamic> it) {
    final offerType = it['pricingType'] ?? it['offerType'] ?? it['offer']?['type'] ?? it['offerData']?['type'];
    final hasOfferPrice = it['offerPrice'] != null || it['offer']?['price'] != null;
    final hasBulkPack = it['offerData']?['discountedPrice'] != null || it['offer']?['data']?['discountedPrice'] != null;
    return offerType != null || hasOfferPrice || hasBulkPack || it['lineIsFixedPrice'] == true;
  }

  bool _isPharmacyItem(Map<String, dynamic> item) => ["PCS", "STRP"].contains(item['sellUnit']);

  double _looseLineTotal(Map<String, dynamic> it) {
    final pricePerBase = _asNum(it['totalPrice']);
    final qtyCount = _asNum(it['deductQty'] ?? it['quantity']);
    final unit = _toLower(it['unit']);
    final val = _asNum(it['unitValue'], double.nan);

    if (["g", "gram", "grams"].contains(unit)) {
      if (!val.isNaN) return pricePerBase * (val / 1000) * qtyCount;
    }
    if (["kg", "kilogram", "kilograms"].contains(unit)) {
      if (!val.isNaN) return pricePerBase * val * qtyCount;
    }
    if (["ml", "milliliter", "milliliters"].contains(unit)) {
      if (!val.isNaN) return pricePerBase * (val / 1000) * qtyCount;
    }
    if (["l", "lt", "liter", "liters"].contains(unit)) {
      if (!val.isNaN) return pricePerBase * val * qtyCount;
    }

    return pricePerBase * qtyCount;
  }

  bool _isLooseItem(Map<String, dynamic> it) => 
      it['loose'] == true || it['quantityLabel'] != null || (it['unit'] != null && it['unitValue'] != null);

  String? _formatLooseQtyTag(Map<String, dynamic> it) {
    if (it['quantityLabel'] != null) return it['quantityLabel'];

    final unit = _toLower(it['unit']);
    final val = _asNum(it['unitValue'], double.nan);
    if (!val.isNaN && val > 0) {
      if (["g", "gram", "grams"].contains(unit)) return "${val.toInt()}g";
      if (["kg", "kilogram", "kilograms"].contains(unit)) return "${val.toInt()}kg";
      if (["ml", "milliliter", "milliliters"].contains(unit)) return "${val.toInt()}ml";
      if (["l", "lt", "liter", "liters"].contains(unit)) return "${val.toInt()}L";
    }
    return null;
  }

  double _lineTotal(Map<String, dynamic> item) {
    if (_isOfferItem(item)) return _asNum(item['totalPrice']);
    if (_isPharmacyItem(item)) return _asNum(item['totalPrice']);
    if (item['loose'] == true) return _looseLineTotal(item);

    final unitPrice = _asNum(item['displayPrice'] ?? item['unitPrice']);
    final qty = _asNum(item['deductQty'] ?? item['quantity'], 1.0);
    if (unitPrice > 0) return unitPrice * qty;

    return _asNum(item['totalPrice']);
  }

  double _originalLineTotal(Map<String, dynamic> item) {
    if (item['originalTotal'] != null) return _asNum(item['originalTotal']);

    final originalPrice = _asNum(item['originalPrice'], double.nan);
    final qty = _asNum(item['deductQty'] ?? item['quantity'], 1.0);
    if (!originalPrice.isNaN && originalPrice > 0) return originalPrice * qty;

    return _lineTotal(item);
  }

  // --- Logic ---

  Future<void> _fetchOrder() async {
    try {
      final res = await Api.get('/api/orders/${widget.orderId}');
      if (res != null) {
        final orderData = res['order'] ?? res;
        setState(() {
          order = orderData;
          loading = false;
        });
        _fetchInvoice(orderData['_id']);
      }
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> _fetchInvoice(String id) async {
    try {
      final res = await Api.get('/api/payments/invoice/order/$id');
      if (res != null && res['success'] == true && res['invoice'] != null) {
        setState(() => invoice = res['invoice']);
      } else {
        _autoGenerateInvoice(id);
      }
    } catch (e) {
      _autoGenerateInvoice(id);
    }
  }

  Future<void> _autoGenerateInvoice(String id) async {
    if (invoice != null || invoiceLoading) return;

    final isCompleted = order?['paymentStatus'] == "COMPLETED";
    final isCOD = (order?['paymentMethod'] ?? "").toString().toUpperCase().contains("COD");
    if (!isCompleted && !isCOD) return;

    setState(() => invoiceLoading = true);
    try {
      String? paymentId;
      try {
        final paymentsEndpoint = Uri(
          path: '/api/payments/transactions',
          queryParameters: {'limit': '100'},
        ).toString();
        final paymentsRes = await Api.get(paymentsEndpoint);
        if (paymentsRes != null && paymentsRes['items'] != null) {
          final payment = (paymentsRes['items'] as List).firstWhere(
            (p) => p['appOrderId'] == widget.orderId || p['appOrderId'].toString() == id,
            orElse: () => null,
          );
          if (payment != null) paymentId = payment['_id'] ?? payment['id'];
        }
      } catch (e) {
        debugPrint("Invoice payment lookup failed: $e");
      }

      final res = await Api.post('/api/payments/invoice/generate', {
        if (paymentId != null) 'paymentId': paymentId,
        'orderId': id,
        'method': 'auto',
      });

      if (res != null && res['success'] == true) {
        if (!mounted) return;
        setState(() => invoice = res['invoice']);
      }
    } catch (e) {
      debugPrint("Invoice generation failed: $e");
    } finally {
      if (mounted) {
        setState(() => invoiceLoading = false);
      }
    }
  }

  Map<String, dynamic> _calculateSummary() {
    final items = (order?['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    double subtotalAmount = 0;
    double originalSubtotal = 0;

    for (var item in items) {
      subtotalAmount += _lineTotal(item);
      originalSubtotal += _originalLineTotal(item);
    }

    final promoDiscount = _asNum(order?['promoDiscount'] ?? order?['discount'] ?? order?['couponDiscount']);
    final deliveryCharge = _asNum(order?['deliveryCharge'] ?? order?['shippingCharge'] ?? order?['deliveryFee']);
    final handlingCharge = _asNum(order?['packagingCharge'] ?? order?['handlingCharge'] ?? order?['serviceCharge'] ?? order?['paymentGatewayCharge']);
    final salesTax = _asNum(order?['salesTax'] ?? order?['taxAmount']);
    
    final finalPayable = _asNum(order?['grandTotal'] ?? order?['finalTotal'] ?? order?['totalAmount'] ?? order?['paidAmount'], double.nan);

    final grandTotal = !finalPayable.isNaN
        ? finalPayable
        : subtotalAmount - promoDiscount + deliveryCharge + handlingCharge + salesTax;

    final totalSavings = (originalSubtotal - subtotalAmount + promoDiscount).clamp(0.0, double.infinity);

    return {
      'items': items,
      'subtotalAmount': subtotalAmount,
      'originalSubtotal': originalSubtotal,
      'promoDiscount': promoDiscount,
      'deliveryCharge': deliveryCharge,
      'handlingCharge': handlingCharge,
      'salesTax': salesTax,
      'grandTotal': grandTotal,
      'totalSavings': totalSavings,
    };
  }

  Future<void> _handleBuyAgain() async {
    final cartContext = Provider.of<CartContext>(context, listen: false);
    final restaurantId = order?['restaurantId'];
    final businessId = restaurantId is Map ? restaurantId['_id'] : restaurantId;
    if (businessId == null) return;
    
    // Check if cart has items from another store
    final existingRestId = cartContext.restaurantId;
    if (existingRestId != null && existingRestId.toString() != businessId.toString()) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => _ResetCartDialog(),
      );
      if (!mounted) return;
      if (confirm != true) return;
      await cartContext.clearCart();
      if (!mounted) return;
    }

    setState(() => buyAgainLoading = true);
    try {
      final businessName = (order?['restaurantName'] ?? "Store").toString();
      final serviceType = (order?['orderType'] ?? "delivery").toString();
      final paymentModes = (order?['paymentModesAccepted'] as List?)?.cast<String>() ?? [];
      final businessType = (order?['businessType'] ?? "restaurant").toString();
      final pincode = (order?['pincode'] ?? "").toString();
      final country = (order?['restaurantCountry'] ?? "India").toString();
      final currency = (order?['currency'] ?? "INR").toString();

      final itemsToAdd = ((order?['items'] as List?) ?? []).map((it) {
        return {
          'itemId': it['itemId'] ?? it['menuItemId'] ?? it['_id'],
          'name': it['name'],
          'quantity': (it['quantity'] ?? 1).toInt(),
          'quantityValue': it['unitValue'] ?? 1,
          'quantityLabel': it['quantityLabel'] ?? "${it['unitValue'] ?? 1} ${it['unit'] ?? "unit"}",
          'totalPrice': _asNum(it['totalPrice']),
          'unitPrice': _asNum(it['totalPrice']),
          'displayPrice': _asNum(it['totalPrice']),
          'foodType': it['foodType'],
          'photos': (it['photos'] as List?)?.whereType<String>().toList() ?? [],
          'unit': it['unit'] ?? "unit",
          'unitValue': it['unitValue'] ?? 1,
          'loose': it['loose'] == true,
          'pricingType': it['pricingType'] ?? "regular",
          'hasVariants': it['hasVariants'] == true,
          'variantId': it['variantId'],
          'variantAttributes': it['variantAttributes'],
          'restaurantCountry': country,
          'currency': currency,
          'isVeg': it['isVeg'] ?? (it['foodType'] == "veg"),
        };
      }).toList();

      final result = await cartContext.addToCart(
        restaurantId: businessId.toString(),
        restaurantName: businessName,
        items: itemsToAdd,
        serviceType: serviceType,
        paymentModes: paymentModes,
        businessType: businessType,
        pincode: pincode,
        country: country
      );

      if (!mounted) return;
      if (result['success'] == true) {
        Navigator.pushNamed(context, '/checkout');
      }
    } catch (e) {
      debugPrint("Buy again failed: $e");
    } finally {
      if (mounted) {
        setState(() => buyAgainLoading = false);
      }
    }
  }

  Future<void> _handleDownloadInvoice() async {
    if (invoice == null) return;
    final url = invoice?['razorpayInvoiceUrl'] ?? "${Api.baseUrl}/api/payments/invoice/${invoice?['_id']}/download";
    final uri = Uri.tryParse(url.toString());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.orange)),
      );
    }

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: Text("Order Details")),
        body: Center(child: Text("Order not found.")),
      );
    }

    final summary = _calculateSummary();
    final deliveredAt = order?['deliveredAt'] ?? order?['updatedAt'] ?? order?['createdAt'];
    final address = order?['deliveryAddress']?['address'] ?? 
                    order?['deliveryAddress']?['streetAddress'] ?? 
                    order?['customerAddress']?['streetAddress'] ??
                    order?['shippingAddress']?['address'] ??
                    order?['address'] ?? "-";

    return Scaffold(
      backgroundColor: Color(0xFFF4F4F4),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 180, top: 110),
            child: Column(
              children: [
                // Header Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const SizedBox(width: 36), // Alignment matching React
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Order #${widget.orderId}", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                            Text("${summary['items'].length} items", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Text(_buildEtaText(order), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.orange)),
                    ],
                  ),
                ),

                // Product Details
                _buildSection(
                  title: "Product Details",
                  icon: LucideIcons.checkCircle2,
                  child: Column(
                    children: (summary['items'] as List).map((item) {
                      final total = _lineTotal(item);
                      final original = _originalLineTotal(item);
                      final showOriginal = original > total;
                      final qty = _asNum(item['quantity'], 1.0).toInt();
                      final qtyText = "$qty ${qty > 1 ? "pcs" : "pc"}";
                      final looseLabel = _isLooseItem(item) ? _formatLooseQtyTag(item) : null;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 56, height: 56,
                              decoration: BoxDecoration(color: Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(16)),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: ImageUtils.buildImage(item['photos']?.isNotEmpty == true ? item['photos'][0] : ""),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['name'] ?? "", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                                  const SizedBox(height: 4),
                                  Text(looseLabel != null ? "$looseLabel • 1 unit" : "$qtyText • 1 unit", style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(_formatCurrency(total, order?['currency'] ?? "INR"), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                                if (showOriginal)
                                  Text(_formatCurrency(original, order?['currency'] ?? "INR"), style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Bill Details
                _buildSection(
                  title: "Bill details",
                  child: Column(
                    children: [
                      _buildBillRow(
                        "Items total", 
                        _formatCurrency(summary['subtotalAmount'], order?['currency'] ?? "INR"),
                        originalAmount: summary['originalSubtotal'] > summary['subtotalAmount'] ? _formatCurrency(summary['originalSubtotal'], order?['currency'] ?? "INR") : null,
                        badge: summary['totalSavings'] > 0 ? "Saved ${_formatCurrency(summary['totalSavings'], order?['currency'] ?? "INR")}" : null,
                      ),
                      _buildBillRow(
                        "Delivery charge", 
                        summary['deliveryCharge'] > 0 ? _formatCurrency(summary['deliveryCharge'], order?['currency'] ?? "INR") : "FREE",
                        isFree: summary['deliveryCharge'] <= 0,
                      ),
                      _buildBillRow("Handling charge", _formatCurrency(summary['handlingCharge'], order?['currency'] ?? "INR")),
                      if (summary['salesTax'] > 0)
                        _buildBillRow(order?['taxLabel'] ?? "Tax", _formatCurrency(summary['salesTax'], order?['currency'] ?? "INR")),
                      
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Container(height: 1, decoration: BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE2E8F0), style: BorderStyle.solid)))),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Grand total", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          Text(_formatCurrency(summary['grandTotal'], order?['currency'] ?? "INR"), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                        ],
                      ),
                      if (summary['totalSavings'] > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Your total savings", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF4F8DFD))),
                              Text(_formatCurrency(summary['totalSavings'], order?['currency'] ?? "INR"), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF4F8DFD))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Order Details
                _buildSection(
                  title: "Order Details",
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailItem("Order #${widget.orderId}", "${summary['items'].length} items", isTitle: true),
                      _buildDetailItem("Delivery Address", address),
                      _buildDetailItem("Order Placed at", _formatDateTime(order?['createdAt'])),
                      _buildDetailItem("Order Arrived at", _formatDateTime(deliveredAt)),
                      _buildDetailItem("Payment mode", (order?['paymentMethod'] ?? "-").toString()),
                      _buildDetailItem("Order Type", (order?['orderType'] ?? "online").toString().toLowerCase(), highlight: true),
                      _buildDetailItem("Payment Status", (order?['paymentStatus'] ?? "-").toString(), highlight: true),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: invoice == null || invoiceLoading ? null : _handleDownloadInvoice,
                        icon: invoiceLoading ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange)) : Icon(LucideIcons.fileDown, size: 14),
                        label: Text("Download Invoice"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange,
                          side: BorderSide(color: Colors.orange.shade200),
                          shape: StadiumBorder(),
                          textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                // Support Button
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(context, '/account/support'),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)]),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(color: Color(0xFFFFF1E8), shape: BoxShape.circle),
                            child: Icon(LucideIcons.messageCircle, color: Colors.orange, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Need help with this order?", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                                Text("Find your issue or reach via chat", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              ],
                            ),
                          ),
                          Icon(LucideIcons.chevronRight, size: 16, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Navbar
          Positioned(
            top: 0, left: 0, right: 0,
            child: MobileNavbar(
              onSearch: (text) {
                if (text.trim().isEmpty) return;
                Navigator.pushNamed(context, '/products/category', arguments: {'search': text.trim()});
              },
            ),
          ),

          // Bottom Action
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 32),
              decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
              child: ElevatedButton(
                onPressed: buyAgainLoading ? null : _handleBuyAgain,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  elevation: 0,
                  shadowColor: Colors.orange.withValues(alpha: 0.28),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (buyAgainLoading) ...[
                      SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                      const SizedBox(width: 8),
                    ],
                    Text("Order Again", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, IconData? icon, required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: Colors.orange), const SizedBox(width: 8)],
              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: icon != null ? Colors.orange : Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildBillRow(String label, String amount, {String? originalAmount, String? badge, bool isFree = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(label, style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Color(0xFFE7F7EF), borderRadius: BorderRadius.circular(20)),
                  child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF12A150))),
                ),
              ],
            ],
          ),
          Row(
            children: [
              if (originalAmount != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(originalAmount, style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                ),
              Text(amount, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isFree ? Color(0xFF12A150) : Color(0xFF1E293B))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String title, String subtitle, {bool isTitle = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isTitle ? title : title, style: TextStyle(fontSize: 13, fontWeight: isTitle ? FontWeight.bold : FontWeight.normal, color: isTitle ? Color(0xFF1E293B) : Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 13, fontWeight: highlight || isTitle ? FontWeight.bold : FontWeight.normal, color: highlight ? Colors.orange : Color(0xFF1E293B))),
        ],
      ),
    );
  }
}

class _ResetCartDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Replace current cart?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            const SizedBox(height: 8),
            Text("Your current cart has items from another store. To order again, we need to clear it first.", style: TextStyle(fontSize: 14, color: Color(0xFF64748B))),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: Text("Cancel", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, padding: EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: Text("Continue", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
