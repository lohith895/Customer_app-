import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

import '../api/api.dart';
import '../models/coupon_model.dart';
import '../utils/checkout_utils.dart';

class MobileCouponsPage extends StatefulWidget {
  static const String routeName = '/coupons';

  const MobileCouponsPage({super.key});

  @override
  State<MobileCouponsPage> createState() => _MobileCouponsPageState();
}

class _MobileCouponsPageState extends State<MobileCouponsPage> {
  bool _isLoading = true;
  List<CouponOffer> _couponOffers = [];
  
  final Map<String, dynamic> _typeMeta = {
    "grocery": {"title": "Grocery Deals", "colors": [Color(0xFF10B981), Color(0xFFA3E635)], "soft": Color(0xFFECFDF5), "softText": Color(0xFF047857)},
    "pharmacy": {"title": "Medicine Deals", "colors": [Color(0xFF0EA5E9), Color(0xFF22D3EE)], "soft": Color(0xFFF0F9FF), "softText": Color(0xFF0369A1)},
    "restaurant": {"title": "Food Deals", "colors": [Color(0xFFF97316), Color(0xFFFBBF24)], "soft": Color(0xFFFFF7ED), "softText": Color(0xFFC2410C)},
    "cloth": {"title": "Fashion Deals", "colors": [Color(0xFFD946EF), Color(0xFFF472B6)], "soft": Color(0xFFFDF2F8), "softText": Color(0xFFBE185D)},
  };

  @override
  void initState() {
    super.initState();
    _loadCoupons();
  }

  Future<void> _loadCoupons() async {
    setState(() => _isLoading = true);
    
    try {
      // In a real app, this would get from a provider like AllBusinessesProvider
      // For now, we'll fetch businesses first
      final businessesRes = await Api.get('/api/restaurant/public/all-businesses');
      final List businesses = businessesRes is List ? businessesRes : (businessesRes?['data'] ?? []);

      final List<CouponOffer> aggregated = [];

      final results = await Future.wait(businesses.map((business) async {
        final bId = business['_id'];
        final bName = business['name'] ?? "Store";
        final bType = CheckoutUtils.resolveBusinessType(business['type']);

        try {
          final resPair = await Future.wait([
            Api.get('/api/cart-offers?businessId=$bId'),
            Api.get('/api/promocodes/public-active?businessId=$bId'),
          ]);

          final List offersRaw = resPair[0] is List ? resPair[0] : (resPair[0]?['data'] ?? []);
          final List promosRaw = resPair[1]?['promoCodes'] ?? [];

          final List<CouponOffer> businessCoupons = [];

          // Normalize Offers
          for (var o in offersRaw) {
            if (o['isActive'] != true) continue;
            final isFree = o['type'] == "FREE_DELIVERY_THRESHOLD";
            businessCoupons.add(CouponOffer(
              id: "offer-${o['_id']}",
              businessId: bId,
              storeName: bName,
              businessType: bType,
              eyebrow: isFree ? "Free" : "Offer",
              value: isFree ? "FREE DELIVERY" : "${o['percentOff']}% OFF",
              subtitle: "Above ${CheckoutUtils.formatRupees(o['threshold'])}",
              rank: 2,
              rawBusiness: business,
            ));
          }

          // Normalize Promos
          for (var p in promosRaw) {
            final isFree = p['discountType'] == "free_delivery";
            final isPct = p['discountType'] == "percentage";
            businessCoupons.add(CouponOffer(
              id: "promo-${p['_id']}",
              businessId: bId,
              storeName: bName,
              businessType: bType,
              eyebrow: isFree ? "Free" : "Coupon",
              value: isFree ? "FREE DELIVERY" : (isPct ? "${p['discount']}% OFF" : "${CheckoutUtils.formatRupees(p['discount'])} OFF"),
              subtitle: (p['minimumOrderAmount'] ?? 0) > 0 ? "Above ${CheckoutUtils.formatRupees(p['minimumOrderAmount'])}" : (p['couponCode'] ?? ""),
              code: p['couponCode'],
              rank: 1,
              rawBusiness: business,
            ));
          }

          return businessCoupons;
        } catch (_) {
          return <CouponOffer>[];
        }
      }));

      for (var list in results) {
        aggregated.addAll(list);
      }

      // De-duplicate and Sort
      final seen = <String>{};
      final unique = aggregated.where((c) => seen.add(c.id)).toList();
      
      setState(() {
        _couponOffers = unique;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Load coupons error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _getGroupedCoupons();
    final orderedTypes = ["grocery", "pharmacy", "restaurant", "cloth"].where((t) => (grouped[t] ?? []).isNotEmpty).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black, size: 20), onPressed: () => Navigator.pop(context)),
        title: const Text("Coupons", style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading 
          ? _buildLoadingState() 
          : orderedTypes.isEmpty 
              ? _buildEmptyState()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildHeaderCard(),
                      const SizedBox(height: 12),
                      ...orderedTypes.map((type) => _buildTypeSection(type, grouped[type]!)),
                      const SizedBox(height: 20),
                      const Text("Tap any card to open the related store", style: TextStyle(fontSize: 10, color: Colors.grey)),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20)]),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44, width: 44,
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.card_giftcard, color: Colors.orange, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("Coupons & Offers", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text("Explore the same active deals shown on the home page and open the store directly from here.", style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4)),
          ])),
        ],
      ),
    );
  }

  Widget _buildTypeSection(String type, List<CouponOffer> coupons) {
    final meta = _typeMeta[type]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20)]),
      child: Column(
        children: [
          Row(children: [
            Container(height: 10, width: 10, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: meta['colors']))),
            const SizedBox(width: 8),
            Text(meta['title'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(width: 6),
            Text("${coupons.length}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
          const SizedBox(height: 12),
          ...coupons.map((c) => _CouponCard(coupon: c, meta: meta)),
        ],
      ),
    );
  }

  Map<String, List<CouponOffer>> _getGroupedCoupons() {
    final Map<String, List<CouponOffer>> grouped = {};
    for (var c in _couponOffers) {
      final type = CheckoutUtils.resolveBusinessType(c.businessType);
      if (type.isEmpty) continue;
      grouped.putIfAbsent(type, () => []).add(c);
    }
    grouped.forEach((key, list) {
      list.sort((a, b) => a.rank.compareTo(b.rank));
    });
    return grouped;
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 3,
      itemBuilder: (_, __) => Container(
        height: 150, margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.confirmation_num_outlined, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          const Text("No coupons available right now", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          const Text("Active deals and promo codes will appear here.", style: TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _CouponCard extends StatelessWidget {
  final CouponOffer coupon;
  final Map<String, dynamic> meta;

  const _CouponCard({required this.coupon, required this.meta});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final type = CheckoutUtils.resolveBusinessType(coupon.businessType);
        Navigator.pushNamed(context, '/$type/${coupon.businessId}', arguments: coupon.rawBusiness);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.grey.shade100)),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 44, width: 44,
                  decoration: BoxDecoration(gradient: LinearGradient(colors: meta['colors'], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.percent, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: meta['soft'], borderRadius: BorderRadius.circular(20)),
                    child: Text(coupon.eyebrow, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: meta['softText'], letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text(coupon.value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(coupon.storeName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                  const SizedBox(height: 2),
                  Text(coupon.subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ])),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (coupon.code != null) GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: coupon.code!));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${coupon.code} copied!"), duration: const Duration(seconds: 1)));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFF8F8F7), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                        child: const Row(children: [Icon(Icons.copy, size: 12, color: Colors.grey), SizedBox(width: 4), Text("Copy", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))]),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text("Open store", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
                  ],
                )
              ],
            ),
            if (coupon.code != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD1FAE5))),
                child: Text(coupon.code!, style: const TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2)),
              )
            ]
          ],
        ),
      ),
    );
  }
}
