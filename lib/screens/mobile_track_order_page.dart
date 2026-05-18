import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:socket_io_client/socket_io_client.dart' as io_client;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api.dart';
import '../context/auth_context.dart';

class MobileTrackOrderPage extends StatefulWidget {
  static const String routeName = '/account/track-order';

  final String? orderId;
  final bool isPublic;
  final String? publicEmail;

  const MobileTrackOrderPage({
    super.key,
    this.orderId,
    this.isPublic = false,
    this.publicEmail,
  });

  @override
  State<MobileTrackOrderPage> createState() => _MobileTrackOrderPageState();
}

class _MobileTrackOrderPageState extends State<MobileTrackOrderPage> {
  GoogleMapController? _mapController;
  io_client.Socket? _socket;
  
  List<dynamic> orders = [];
  bool isLoading = true;
  String? error;
  String? activeId;
  bool detailsOpen = true;
  bool geocoding = false;

  Map<String, dynamic> td = {
    'customer': null,
    'delivery': null,
    'partner': null,
    'heading': 0.0,
    'speed': 0.0,
    'history': [],
  };

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _socket?.disconnect();
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() => isLoading = true);
    try {
      if (widget.isPublic && widget.orderId != null && widget.publicEmail != null) {
        final res = await Api.get('/api/orders/order-status/${widget.orderId}?email=${Uri.encodeComponent(widget.publicEmail!)}');
        if (res != null) {
          setState(() {
            orders = [res];
            activeId = widget.orderId;
          });
        } else {
          setState(() => error = "Failed to load order or email does not match");
        }
      } else {
        final authCtx = context.read<AuthContext>();
        if (authCtx.user == null) {
          setState(() => isLoading = false);
          return;
        }

        final res = await Api.get('/api/orders/order-history');
        if (res != null) {
          final all = res is List ? res : (res['orders'] ?? []);
          final done = ["ORDER_DELIVERED", "ORDER_PICKED_UP", "CANCELLED"];
          
          List sorted = List.from(all);
          sorted.sort((a, b) {
            final aActive = !done.contains(a['status']);
            final bActive = !done.contains(b['status']);
            if (aActive != bActive) return aActive ? -1 : 1;
            final dateA = DateTime.tryParse(a['createdAt'] ?? "") ?? DateTime(1970);
            final dateB = DateTime.tryParse(b['createdAt'] ?? "") ?? DateTime(1970);
            return dateB.compareTo(dateA);
          });

          setState(() {
            orders = sorted;
            activeId = widget.orderId ?? (sorted.isNotEmpty ? sorted[0]['_id'] : null);
          });
        }
      }

      if (activeId != null) {
        await _fetchTracking(activeId!);
        _connectSocket(activeId!);
      }
    } catch (e) {
      setState(() => error = "Failed to load orders");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchTracking(String orderId) async {
    try {
      final data = await Api.get('/api/location/tracking/$orderId');
      if (data == null) return;

      final customerLoc = data['locations']?['customer'];
      final deliveryLoc = data['locations']?['deliveryPartner'];

      LatLng? customerCoords;
      if (customerLoc != null && _validCoords(customerLoc['latitude'], customerLoc['longitude'])) {
        customerCoords = LatLng(
          double.parse(customerLoc['latitude'].toString()),
          double.parse(customerLoc['longitude'].toString()),
        );
      }

      LatLng? deliveryCoords;
      if (deliveryLoc != null && _validCoords(deliveryLoc['latitude'], deliveryLoc['longitude'])) {
        deliveryCoords = LatLng(
          double.parse(deliveryLoc['latitude'].toString()),
          double.parse(deliveryLoc['longitude'].toString()),
        );
      }

      setState(() {
        td['customer'] = customerCoords;
        td['delivery'] = deliveryCoords;
        td['partner'] = data['deliveryPartner'];
        td['heading'] = double.tryParse((deliveryLoc?['heading'] ?? 0).toString()) ?? 0.0;
        td['speed'] = double.tryParse((deliveryLoc?['speed'] ?? 0).toString()) ?? 0.0;
        td['history'] = data['trackingHistory'] ?? [];
      });

      _updateMapCamera();
    } catch (e) {
      debugPrint("[fetchTracking] Error: $e");
    }
  }

  void _connectSocket(String orderId) {
    _socket?.disconnect();
    _socket = io_client.io(Api.baseUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    _socket!.onConnect((_) {
      _socket!.emit('joinOrderRoom', orderId);
    });

    _socket!.on('deliveryPartnerLocation', (data) {
      if (data['orderId'].toString() != activeId) return;
      setState(() {
        td['delivery'] = LatLng(
          double.parse(data['latitude'].toString()),
          double.parse(data['longitude'].toString()),
        );
        td['heading'] = double.tryParse((data['heading'] ?? td['heading']).toString()) ?? 0.0;
        td['speed'] = double.tryParse((data['speed'] ?? td['speed']).toString()) ?? 0.0;
        
        List history = List.from(td['history']);
        history.add({
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'timestamp': DateTime.now().toIso8601String(),
        });
        if (history.length > 100) history.removeAt(0);
        td['history'] = history;
      });
    });

    _socket!.on('orderStatusUpdate', (data) {
      final id = data['_id'] ?? data['orderId'];
      if (id.toString() != activeId) return;
      
      setState(() {
        orders = orders.map((order) {
          if (order['_id'].toString() == activeId) {
            return Map<String, dynamic>.from(order)..addAll(data);
          }
          return order;
        }).toList();
      });
      _fetchTracking(activeId!);
    });
  }

  bool _validCoords(dynamic lat, dynamic lng) {
    if (lat == null || lng == null) return false;
    final l = double.tryParse(lat.toString());
    final n = double.tryParse(lng.toString());
    if (l == null || n == null) return false;
    if (l == 0 && n == 0) return false;
    return true;
  }

  void _updateMapCamera() {
    if (!mounted || _mapController == null) return;
    
    List<LatLng> points = [];
    if (td['customer'] != null) points.add(td['customer']);
    
    final order = orders.firstWhere((o) => o['_id'] == activeId, orElse: () => null);
    final status = _normalizeStatus(order?['status']);
    if (status == "OUT_FOR_DELIVERY" && td['delivery'] != null) {
      points.add(td['delivery']);
    }

    if (points.isEmpty) return;

    if (points.length == 1) {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(points[0], 15));
    } else {
      LatLngBounds bounds = LatLngBounds(
        southwest: LatLng(
          math.min(points[0].latitude, points[1].latitude),
          math.min(points[0].longitude, points[1].longitude),
        ),
        northeast: LatLng(
          math.max(points[0].latitude, points[1].latitude),
          math.max(points[0].longitude, points[1].longitude),
        ),
      );
      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 56));
    }
  }

  String _normalizeStatus(String? status) {
    // Ported from normalizeCustomerOrderStatus logic
    if (status == null) return "ORDER_PLACED";
    final s = status.toUpperCase();
    if (s == "ORDER_PLACED") return "ORDER_PLACED";
    if (s == "ACCEPTED" || s == "PREPARING") return "ACCEPTED";
    if (s == "ORDER_DELIVERY_READY" || s == "READY") return "ORDER_DELIVERY_READY";
    if (s == "OUT_FOR_DELIVERY") return "OUT_FOR_DELIVERY";
    if (s == "ORDER_DELIVERED" || s == "DELIVERED") return "ORDER_DELIVERED";
    if (s == "CANCELLED") return "CANCELLED";
    return s;
  }

  String _getEtaText(dynamic order, String? liveEta, bool isLive) {
    if (isLive && liveEta != null) return liveEta;
    final explicit = order['eta'] ?? order['estimatedDeliveryTime'] ?? order['estimatedTime'];
    if (explicit != null) return explicit.toString().replaceAll("minutes", "Mins").replaceAll("minute", "Min");
    
    final status = _normalizeStatus(order['status']);
    if (status == "ACCEPTED") return "8 Mins";
    if (status == "ORDER_DELIVERY_READY") return "5 Mins";
    if (status == "OUT_FOR_DELIVERY") return "4 Mins";
    if (status == "ORDER_DELIVERED" || status == "ORDER_PICKED_UP") return "Done";
    if (status == "CANCELLED") return "--";
    return "12 Mins";
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return _buildLoading();
    if (error != null || orders.isEmpty) return _buildError();

    final activeOrder = orders.firstWhere((o) => o['_id'] == activeId);
    final status = _normalizeStatus(activeOrder['status']);
    final isLive = status == "OUT_FOR_DELIVERY";
    final isCancelled = status == "CANCELLED";
    final isDone = ["ORDER_DELIVERED", "ORDER_PICKED_UP"].contains(status);

    String? liveEta;
    double? distance;
    if (isLive && td['delivery'] != null && td['customer'] != null) {
      final km = _haversineDistance(td['delivery'], td['customer']);
      distance = km;
      liveEta = _formatEta(km, td['speed']);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (orders.length > 1) _buildOrderSwitcher(),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildMapSection(isLive),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildStatusCard(activeOrder, liveEta, distance, isLive),
                        if (isCancelled) _buildCancelledBanner(),
                        if (isDone) _buildDoneBanner(status),
                        if (isLive && td['partner'] != null) _buildPartnerCard(),
                        _buildDetailsCard(activeOrder),
                        _buildHelpCard(),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 2))],
              ),
              child: const Icon(Icons.chevron_left, size: 22),
            ),
          ),
          const SizedBox(width: 16),
          const Text("Order Tracking", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        ],
      ),
    );
  }

  Widget _buildOrderSwitcher() {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: math.min(orders.length, 8),
        itemBuilder: (context, index) {
          final o = orders[index];
          final isActive = o['_id'] == activeId;
          return GestureDetector(
            onTap: () {
              setState(() => activeId = o['_id']);
              _fetchTracking(o['_id']);
              _connectSocket(o['_id']);
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? Colors.orange : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? Colors.orange : Colors.grey.shade200),
              ),
              child: Text(
                "#${o['_id'].toString().substring(math.max(0, o['_id'].toString().length - 5)).toUpperCase()}",
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? Colors.white : Colors.grey.shade500),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMapSection(bool isLive) {
    Set<Marker> markers = {};
    if (td['customer'] != null) {
      markers.add(Marker(
        markerId: const MarkerId('customer'),
        position: td['customer'],
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure), // Replace with custom asset if needed
      ));
    }
    if (isLive && td['delivery'] != null) {
      markers.add(Marker(
        markerId: const MarkerId('delivery'),
        position: td['delivery'],
        rotation: td['heading'],
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet), // Replace with custom asset if needed
      ));
    }

    Set<Polyline> polylines = {};
    if (isLive && td['delivery'] != null && td['customer'] != null) {
      polylines.add(Polyline(
        polylineId: const PolylineId('route'),
        points: [td['delivery'], td['customer']],
        color: Colors.deepPurple,
        width: 4,
      ));
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.35,
      decoration: const BoxDecoration(
        color: Color(0xFFEEF1F5),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: GoogleMap(
          initialCameraPosition: const CameraPosition(target: LatLng(16.5062, 80.648), zoom: 14),
          onMapCreated: (c) => _mapController = c,
          markers: markers,
          polylines: polylines,
          zoomControlsEnabled: false,
          myLocationButtonEnabled: false,
        ),
      ),
    );
  }

  Widget _buildStatusCard(dynamic order, String? liveEta, double? distance, bool isLive) {
    final heroEta = _getEtaText(order, liveEta, isLive);
    final otp = order['deliveryOtp'] ?? order['pickupOtp'] ?? order['otp'];
    final storeName = order['restaurantName'] ?? order['businessName'] ?? "Store";
    final phone = td['partner']?['mobileNumber'] ?? order['restaurantPhone'];

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 50, offset: const Offset(0, 16))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Arriving in", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey)),
                Text(heroEta, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00))),
                Text(_getHeroSubtitle(order['status']), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                if (otp != null) Text("OTP: $otp", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFFF6B00))),
                if (distance != null && isLive)
                  Text(
                    distance < 1 ? "${(distance * 1000).round()} m away" : "${distance.toStringAsFixed(1)} km away",
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Store", style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(storeName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                if (phone != null)
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse("tel:$phone")),
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(color: Color(0xFFFFF1F4), shape: BoxShape.circle),
                      child: const Icon(Icons.phone, size: 18, color: Color(0xFFFF5B8A)),
                    ),
                  ),
              ],
            ),
          ),
          _buildProgressStepper(order['status'], order['orderType']),
        ],
      ),
    );
  }

  Widget _buildProgressStepper(String? status, String? type) {
    final normalized = _normalizeStatus(status);
    final isDelivery = type?.toLowerCase() == "delivery";
    final steps = isDelivery 
      ? [
          {'key': 'ORDER_PLACED', 'icon': LucideIcons.clock, 'label': 'Placed'},
          {'key': 'ACCEPTED', 'icon': LucideIcons.utensils, 'label': 'Preparing'},
          {'key': 'ORDER_DELIVERY_READY', 'icon': LucideIcons.package, 'label': 'Ready'},
          {'key': 'OUT_FOR_DELIVERY', 'icon': LucideIcons.package, 'label': 'On Way'},
          {'key': 'ORDER_DELIVERED', 'icon': LucideIcons.checkCircle2, 'label': 'Delivered'},
        ]
      : [
          {'key': 'ORDER_PLACED', 'icon': LucideIcons.clock, 'label': 'Placed'},
          {'key': 'ACCEPTED', 'icon': LucideIcons.utensils, 'label': 'Preparing'},
          {'key': 'ORDER_PICKUP_READY', 'icon': LucideIcons.package, 'label': 'Ready'},
          {'key': 'ORDER_PICKED_UP', 'icon': LucideIcons.checkCircle2, 'label': 'Picked Up'},
        ];

    final currentStep = _getStepIndex(normalized, isDelivery);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(steps.length, (index) {
          final s = steps[index];
          final done = index < currentStep;
          final active = index == currentStep;
          return Column(
            children: [
              Container(
                width: 24, height: 24,
                decoration: BoxDecoration(
                  color: (done || active) ? const Color(0xFFF3D48F) : const Color(0xFFEEF1F4),
                  shape: BoxShape.circle,
                  border: Border.all(color: (done || active) ? const Color(0xFFD9AD54) : Colors.grey.shade200),
                ),
                child: Center(
                  child: Icon(
                    done ? Icons.check : s['icon'] as IconData, 
                    size: 12, 
                    color: (done || active) ? const Color(0xFF7A5610) : Colors.grey.shade400
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(s['label'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: (done || active) ? Colors.black : Colors.grey)),
            ],
          );
        }),
      ),
    );
  }

  int _getStepIndex(String status, bool isDelivery) {
    if (status == "CANCELLED") return -1;
    if (status == "ORDER_PLACED") return 0;
    if (status == "ACCEPTED") return 1;
    if (isDelivery) {
      if (status == "ORDER_DELIVERY_READY") return 2;
      if (status == "OUT_FOR_DELIVERY") return 3;
      if (status == "ORDER_DELIVERED") return 4;
    } else {
      if (status == "ORDER_PICKUP_READY") return 2;
      if (status == "ORDER_PICKED_UP") return 3;
    }
    return 0;
  }

  Widget _buildCancelledBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFEBEE), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.red.shade100)),
      child: const Row(
        children: [
          Icon(Icons.cancel, color: Colors.red),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Order Cancelled", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                Text("Refund is usually processed in 3 to 5 business days.", style: TextStyle(fontSize: 12, color: Colors.red)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoneBanner(String status) {
    final label = status == "ORDER_PICKED_UP" ? "Order Picked Up" : "Order Delivered";
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.green.shade100)),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                const Text("Thank you for your order.", style: TextStyle(fontSize: 12, color: Colors.green)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerCard() {
    final partner = td['partner'];
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 40)]),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEEF2FF),
            backgroundImage: partner['photo'] != null ? NetworkImage(partner['photo']) : null,
            child: partner['photo'] == null ? const Icon(Icons.person, color: Color(0xFF4F46E5)) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(partner['name'] ?? "Delivery Partner", style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(partner['vehicleNumber'] ?? "Verified", style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => launchUrl(Uri.parse("tel:${partner['mobileNumber']}")),
            child: Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(color: Color(0xFFFFF1F4), shape: BoxShape.circle),
              child: const Icon(Icons.phone, size: 18, color: Color(0xFFFF5B8A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(dynamic order) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 40)]),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => detailsOpen = !detailsOpen),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Order Details", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                Icon(detailsOpen ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
              ],
            ),
          ),
          if (detailsOpen) ...[
            const SizedBox(height: 16),
            _buildDetailRow("Order ID", "#${order['_id'].toString().substring(math.max(0, order['_id'].toString().length - 5)).toUpperCase()}"),
            _buildDetailRow("Items", "${order['items']?.length ?? 0} items"),
            _buildDetailRow("Payment", order['paymentMethod'] ?? "Not specified"),
            _buildDetailRow("Order Type", order['orderType'] ?? "Delivery", accent: true),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool accent = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: accent ? const Color(0xFFFF6B00) : Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildHelpCard() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/account/support'),
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 40)]),
        child: const Row(
          children: [
            CircleAvatar(backgroundColor: Color(0xFFFFF1F4), child: Icon(Icons.headphones, color: Color(0xFFFF5B8A))),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Need help with this order?", style: TextStyle(fontWeight: FontWeight.bold)),
                  Text("Find your issue or reach out via chat", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.orange),
            SizedBox(height: 16),
            Text("Loading order tracking...", style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(error ?? "No Orders Found", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("Place an order to track it here", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: () => _initData(), child: const Text("Try again")),
          ],
        ),
      ),
    );
  }

  double _haversineDistance(LatLng p1, LatLng p2) {
    const r = 6371.0;
    final dLat = (p2.latitude - p1.latitude) * (math.pi / 180.0);
    final dLon = (p2.longitude - p1.longitude) * (math.pi / 180.0);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(p1.latitude * (math.pi / 180.0)) * math.cos(p2.latitude * (math.pi / 180.0)) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  String _formatEta(double km, double speedKmh) {
    final s = speedKmh > 3 ? speedKmh : 25.0;
    final m = ((km / s) * 60).round();
    if (m < 1) return "Now";
    return "$m Min${m != 1 ? "s" : ""}";
  }

  String _getHeroSubtitle(String? status) {
    final normalized = _normalizeStatus(status);
    if (normalized == "ACCEPTED") return "Your Order is Preparing";
    if (normalized == "ORDER_DELIVERY_READY") return "Your Order is Ready";
    if (normalized == "OUT_FOR_DELIVERY") return "Your Order is on the way";
    if (normalized == "ORDER_DELIVERED") return "Your Order has been delivered";
    if (normalized == "ORDER_PICKED_UP") return "Your Order has been picked up";
    if (normalized == "CANCELLED") return "This order has been cancelled";
    return "Your Order is Preparing";
  }
}
