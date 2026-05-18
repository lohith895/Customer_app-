import 'package:flutter/material.dart';
import '../../utils/image_utils.dart';
import 'dart:async';

import '../../api/api.dart';
import '../../screens/mobile_collection_products_page.dart';

class FlashSalesSection extends StatefulWidget {
  const FlashSalesSection({super.key});

  @override
  State<FlashSalesSection> createState() => _FlashSalesSectionState();
}

class _FlashSalesSectionState extends State<FlashSalesSection> {
  List<dynamic> _sales = [];
  bool _loading = true;
  Timer? _timer;
  final Map<String, Duration> _countdowns = {};

  @override
  void initState() {
    super.initState();
    _loadActiveSales();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadActiveSales() async {
    try {
      final res = await Api.get('/api/flashsales/active');
      final List rawSales = (res is List) ? res : (res?['flashSales'] ?? []);
      
      if (mounted) {
        setState(() {
          _sales = rawSales;
          _loading = false;
        });
        _updateCountdowns();
      }
    } catch (e) {
      debugPrint("Load flash sales error: $e");
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _updateCountdowns();
        });
      }
    });
  }

  void _updateCountdowns() {
    final now = DateTime.now();
    for (var sale in _sales) {
      final end = DateTime.parse(sale['endDate']);
      if (end.isAfter(now)) {
        _countdowns[sale['_id']] = end.difference(now);
      } else {
        _countdowns.remove(sale['_id']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox();
    if (_sales.isEmpty) return const SizedBox();

    return Column(
      children: _sales.map((sale) => _FlashSaleSectionItem(sale: sale)).toList(),
    );
  }
}

class _FlashSaleSectionItem extends StatefulWidget {
  final Map<String, dynamic> sale;
  const _FlashSaleSectionItem({required this.sale});

  @override
  State<_FlashSaleSectionItem> createState() => _FlashSaleSectionItemState();
}

class _FlashSaleSectionItemState extends State<_FlashSaleSectionItem> {
  final ScrollController _scrollController = ScrollController();

  void _scroll(bool left) {
    if (_scrollController.hasClients) {
      final offset = _scrollController.offset + (left ? -280 : 280);
      _scrollController.animateTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final products = (sale['products'] as List? ?? []).where((p) => p['isActive'] == true).toList();
    if (products.isEmpty) return const SizedBox();

    // Note: We need to calculate duration here because the parent timer updates state.
    // However, since we are in a sub-widget, we might need a way to rebuild.
    // For now, let's assume the parent's timer will trigger a rebuild of the whole FlashSalesSection.
    final now = DateTime.now();
    final end = DateTime.parse(sale['endDate']);
    final duration = end.isAfter(now) ? end.difference(now) : null;
    
    if (duration == null) return const SizedBox();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sale['name'] ?? "Flash Sale", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined, size: 14, color: Colors.red),
                        const SizedBox(width: 4),
                        Text("Ends in ${_formatDuration(duration)}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red)),
                      ],
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(
                      context, 
                      MobileCollectionProductsPage.routeName,
                      arguments: {'type': 'flash-sale'}
                    );
                  },
                  child: const Text("View All", style: TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.center,
            children: [
              SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: products.map((p) => _FlashSaleCard(product: p, sale: sale)).toList(),
                ),
              ),
              
              // Overlay Arrows
              Positioned(
                left: 8,
                child: _buildArrow(true),
              ),
              Positioned(
                right: 8,
                child: _buildArrow(false),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildArrow(bool left) {
    return GestureDetector(
      onTap: () => _scroll(left),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(
          left ? Icons.chevron_left : Icons.chevron_right,
          size: 20,
          color: Colors.black87,
        ),
      ),
    );
  }
}

class _FlashSaleCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final Map<String, dynamic> sale;

  const _FlashSaleCard({required this.product, required this.sale});

  @override
  Widget build(BuildContext context) {
    final image = ImageUtils.extractImageUrl(product);
    final originalPrice = (product['originalPrice'] ?? 0.0).toDouble();
    final salePrice = (product['salePrice'] ?? 0.0).toDouble();
    final discount = (product['discountPercentage'] ?? 0).round();
    
    final sold = (product['soldCount'] ?? 0).toDouble();
    final limit = (product['stockLimit'] ?? 100).toDouble();
    final progress = (sold / limit).clamp(0.0, 1.0);

    final productId = product['menuItemId'] ?? product['_id'] ?? product['id'];

    return GestureDetector(
      onTap: () {
        if (productId != null) {
          Navigator.pushNamed(context, '/product/$productId', arguments: {'productId': productId});
        }
      },
      child: Container(
        width: 140,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(20)), child: ImageUtils.buildImage(image, height: 120, width: double.infinity, fit: BoxFit.cover)),
              Positioned(top: 8, left: 8, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                child: Text("$discount% OFF", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['name'] ?? "", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text("₹${salePrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.red)),
                    const SizedBox(width: 4),
                    Text("₹${originalPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 10, decoration: TextDecoration.lineThrough, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 10),
                // Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(progress > 0.8 ? Colors.orange : Colors.red),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 4),
                Text("${(progress * 100).toInt()}% sold", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
