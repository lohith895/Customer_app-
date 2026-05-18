import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../api/api.dart';
import '../../utils/image_utils.dart';

class AllStoresSectionMobile extends StatefulWidget {
  const AllStoresSectionMobile({super.key});

  @override
  State<AllStoresSectionMobile> createState() => _AllStoresSectionMobileState();
}

class _AllStoresSectionMobileState extends State<AllStoresSectionMobile> {
  String activeCategory = "all";
  bool isLoading = true;
  List<dynamic> allStores = [];
  List<dynamic> filteredStores = [];

  final List<Map<String, String>> categories = [
    {"label": "All", "key": "all"},
    {"label": "Food", "key": "restaurant"},
    {"label": "Grocery", "key": "grocery"},
    {"label": "Medicines", "key": "pharmacy"},
  ];

  @override
  void initState() {
    super.initState();
    _fetchStores();
  }

  Future<void> _fetchStores() async {
    setState(() => isLoading = true);
    try {
      final res = await Api.get('/api/restaurants/public/all');
      if (res != null) {
        final data = res is List ? res : (res['data'] ?? []);
        setState(() {
          allStores = data;
          _filterStores();
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching stores: $e");
      setState(() => isLoading = false);
    }
  }

  void _filterStores() {
    if (activeCategory == "all") {
      filteredStores = allStores;
    } else {
      filteredStores = allStores.where((s) {
        final type = (s['businessType'] ?? s['type'] ?? "").toString().toLowerCase();
        return type == activeCategory;
      }).toList();
    }
  }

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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "All Stores",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/stores'),
                child: const Row(
                  children: [
                    Text("View all", style: TextStyle(color: Colors.orange, fontSize: 12)),
                    Icon(Icons.chevron_right, color: Colors.orange, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Category Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: categories.map((cat) {
              final active = activeCategory == cat['key'];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    activeCategory = cat['key']!;
                    _filterStores();
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? Colors.orange : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Text(
                    cat['label']!,
                    style: TextStyle(
                      color: active ? Colors.white : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        // Stores List
        SizedBox(
          height: 260,
          child: Stack(
            alignment: Alignment.center,
            children: [
              isLoading
                  ? _buildShimmer()
                  : filteredStores.isEmpty
                      ? _buildEmpty()
                      : ListView.builder(
                          controller: _scrollController,
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.only(left: 16),
                          itemCount: filteredStores.length,
                          itemBuilder: (context, index) {
                            return _buildStoreCard(filteredStores[index]);
                          },
                        ),
              
              if (!isLoading && filteredStores.isNotEmpty) ...[
                Positioned(
                  left: 8,
                  child: _buildArrow(true),
                ),
                Positioned(
                  right: 8,
                  child: _buildArrow(false),
                ),
              ],
            ],
          ),
        ),
      ],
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
          size: 24,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildStoreCard(dynamic store) {
    final name = store['name'] ?? store['businessName'] ?? store['restaurantName'] ?? "Store";
    final img = ImageUtils.extractImageUrl(store);
    
    String formatAddress(dynamic addr) {
      if (addr == null) return "Address not available";
      if (addr is String) return addr;
      if (addr is Map) {
        return addr['formatted'] ?? addr['streetAddress'] ?? addr['address'] ?? (addr.isNotEmpty ? addr.values.first.toString() : "Address available");
      }
      return addr.toString();
    }
    
    final address = formatAddress(store['address']);
    final isOpen = store['online'] == true;

    return Container(
      width: 260,
      margin: const EdgeInsets.only(right: 16, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: ImageUtils.buildImage(
                  img,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isOpen ? Colors.green.withValues(alpha: 0.9) : Colors.red.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isOpen ? "Open" : "Closed",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 12, color: Colors.orange),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        address,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(
                        context, 
                        '/restaurant/${store['_id']}',
                        arguments: {'restaurant': store},
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: const Text("Visit", style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(left: 16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            width: 220,
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Text("No stores found in this category", style: TextStyle(color: Colors.grey)),
    );
  }
}
