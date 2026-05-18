import 'package:flutter/material.dart';
import '../api/api.dart';
import '../utils/image_utils.dart';
import '../widgets/mobile_bottom_nav.dart';

// --- Constants & Cache ---
final Map<String, List<Map<String, dynamic>>> categoriesCache = {};

class MainCategory {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const MainCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}

const List<MainCategory> mainCategories = [
  MainCategory(id: "deals", label: "Deals", icon: Icons.percent, color: Colors.red, bgColor: Color(0xFFFFEBEE)),
  MainCategory(id: "grocery", label: "Grocery", icon: Icons.shopping_basket, color: Colors.green, bgColor: Color(0xFFE8F5E9)),
  MainCategory(id: "pharmacy", label: "Medicine", icon: Icons.medical_services, color: Colors.blue, bgColor: Color(0xFFE3F2FD)),
  MainCategory(id: "restaurant", label: "Food", icon: Icons.restaurant, color: Colors.orange, bgColor: Color(0xFFFFF3E0)),
];

final Map<String, Map<String, String>> categoryImagesByType = {
  "grocery": {
    "flours": "uploads/subcategories/flours.jpg",
    "atta": "uploads/subcategories/flours.jpg",
    "sooji & ravva": "uploads/subcategories/sooji.jpg",
    "honey & sweeteners": "uploads/subcategories/honey.jpg",
    "instant mixes": "uploads/subcategories/instant-mixes.png",
    "whole pulses": "uploads/subcategories/whole-pulses.jpg",
    "dry fruits": "uploads/subcategories/dry-fruits.jpg",
    "home care": "uploads/subcategories/home-care.jpg",
    "personal care": "uploads/subcategories/personal-care.jpg",
    "pooja needs": "uploads/subcategories/pooja-needs.jpg",
    "ginger & garlic": "uploads/subcategories/ginger-garlic.jpg",
    "salt , sugar & jaggery": "uploads/subcategories/salt-sugar&jaggery.png",
    "nuts": "uploads/subcategories/nuts.jpg",
    "dals": "uploads/dals.jpg",
    "rice": "uploads/rice.jpg",
    "spices": "uploads/masala-spices.jpg",
  },
  "pharmacy": {
    "vitamins": "uploads/vitamins.jpg",
    "supplement": "uploads/supplements.jpg",
    "supplements": "uploads/supplements.jpg",
    "ayurvedic": "uploads/ayurvedic.jpg",
  },
  "restaurant": {
    "biryani": "uploads/category-restaurant.jpeg",
  }
};

String getCategoryImage(String name, String businessType) {
  final lowerName = name.toLowerCase().trim();
  final typeMap = categoryImagesByType[businessType] ?? categoryImagesByType["grocery"]!;

  // Try exact match first
  for (var entry in typeMap.entries) {
    if (entry.key.length > 5 && lowerName.contains(entry.key)) return entry.value;
  }
  // Partial match
  for (var entry in typeMap.entries) {
    if (lowerName.contains(entry.key) || entry.key.contains(lowerName)) return entry.value;
  }
  return "uploads/generic_image.png";
}

class MobileCategoriesPage extends StatefulWidget {
  static const String routeName = '/categories';

  const MobileCategoriesPage({super.key});

  @override
  State<MobileCategoriesPage> createState() => _MobileCategoriesPageState();
}

class _MobileCategoriesPageState extends State<MobileCategoriesPage> {
  String selectedMainId = "grocery";
  String sortBy = "default";
  String viewType = "grid";
  bool isLoading = true;
  List<Map<String, dynamic>> sections = [];

  @override
  void initState() {
    super.initState();
    _fetchCategories(selectedMainId);
  }

  Future<void> _fetchCategories(String businessType) async {
    if (categoriesCache.containsKey(businessType)) {
      setState(() {
        sections = categoriesCache[businessType]!;
        isLoading = false;
      });
      return;
    }

    setState(() => isLoading = true);
    try {
      if (businessType == "deals") {
        final res = await Api.get('/api/flashsales/active');
        final sales = res?['data']?['flashSales'] ?? res?['flashSales'] ?? [];
        
        final List<Map<String, dynamic>> dealsSections = [];
        for (var sale in sales) {
          final products = (sale['products'] as List? ?? []).take(6).map((p) => {
            "id": p['menuItemId'],
            "name": p['name'],
            "image": (p['photos'] as List?)?.isNotEmpty == true ? p['photos'][0] : "uploads/generic_image.png",
            "path": "/product/${p['menuItemId']}"
          }).toList();
          if (products.isNotEmpty) {
            dealsSections.add({"title": sale['name'], "items": products});
          }
        }
        categoriesCache[businessType] = dealsSections;
        setState(() => sections = dealsSections);
      } else {
        // Parallel requests
        final results = await Future.wait([
          Api.get('/api/categories?businessType=$businessType'),
          Api.get('/api/menu/public/by-business-type?type=$businessType&page=1&limit=1&includeCategories=true&skipTotal=true'),
        ]).catchError((e) => [null, null]);

        List src1 = [];
        if (results[0] != null) {
          final d = results[0];
          if (d is List) {
            src1 = d;
          } else if (d['data'] is List) {
            src1 = d['data'];
          } else if (d['data']?['categories'] is List) {
            src1 = d['data']['categories'];
          } else if (d['categories'] is List) {
            src1 = d['categories'];
          }
        }

        List src2 = [];
        if (results[1] != null && results[1]['data']?['categories'] is List) {
          src2 = results[1]['data']['categories'];
        }

        // Merge & Deduplicate
        final Map<String, Map<String, dynamic>> catMap = {};
        for (var c in [...src1, ...src2]) {
          final key = c['key'] ?? c['category'] ?? c['name'] ?? "";
          if (key != "" && !catMap.containsKey(key)) {
            catMap[key] = Map<String, dynamic>.from(c)..['name'] = c['name'] ?? c['category'] ?? c['key'] ?? "";
          }
        }
        final allCats = catMap.values.toList();

        // Hierarchy
        final parents = allCats.where((c) => c['parentKey'] == null || c['parentKey'] == "").toList();
        final List<Map<String, dynamic>> mappedSections = parents.map((parent) {
          final children = allCats.where((c) => c['parentKey'] == parent['key']).toList();
          return {
            "title": parent['name'],
            "items": children.isNotEmpty 
              ? children.map((c) => {
                  "id": c['_id'] ?? c['id'] ?? c['key'],
                  "name": c['name'],
                  "image": c['image'] ?? getCategoryImage(c['name'], businessType),
                  "path": "/products/category?category=${parent['key']}&subcategory=${c['key']}"
                }).toList()
              : [{
                  "id": parent['_id'] ?? parent['id'] ?? parent['key'],
                  "name": "All ${parent['name']}",
                  "image": parent['image'] ?? getCategoryImage(parent['name'], businessType),
                  "path": "/products/category?category=${parent['key']}"
                }]
          };
        }).toList();

        categoriesCache[businessType] = mappedSections;
        setState(() => sections = mappedSections);
      }
    } catch (e) {
      debugPrint("Fetch categories error: $e");
      setState(() => sections = []);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showFilterDrawer() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Filters", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () {
                      setState(() { sortBy = "default"; viewType = "grid"; });
                      setModalState(() {});
                    }, 
                    child: const Text("Clear all", style: TextStyle(color: Colors.black))
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text("SORT BY", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                children: [
                  _filterBtn("Default", "default", sortBy, (v) => setModalState(() => setState(() => sortBy = v))),
                  _filterBtn("Name: A to Z", "a-z", sortBy, (v) => setModalState(() => setState(() => sortBy = v))),
                  _filterBtn("Name: Z to A", "z-a", sortBy, (v) => setModalState(() => setState(() => sortBy = v))),
                ],
              ),
              const SizedBox(height: 20),
              const Text("VIEW DISPLAY", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                children: [
                  _filterBtn("Grid View", "grid", viewType, (v) => setModalState(() => setState(() => viewType = v)), icon: Icons.grid_view),
                  _filterBtn("List View", "list", viewType, (v) => setModalState(() => setState(() => viewType = v)), icon: Icons.list),
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8BC8E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text("Apply filters", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterBtn(String label, String value, String current, Function(String) onSelect, {IconData? icon}) {
    final active = current == value;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: active ? const Color(0xFFA66A2E) : Colors.grey), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
      selected: active,
      onSelected: (s) => onSelect(value),
      selectedColor: const Color(0xFFFDF8F4),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(color: active ? const Color(0xFFA66A2E) : Colors.black, fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: active ? const Color(0xFFE8BC8E) : Colors.grey.shade200)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sorting logic
    final List<Map<String, dynamic>> sortedSections = sections.map((s) {
      final List items = List.from(s['items']);
      if (sortBy == "a-z") items.sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
      if (sortBy == "z-a") items.sort((a, b) => b['name'].toString().compareTo(a['name'].toString()));
      return {"title": s['title'], "items": items};
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const MobileBottomNav(activeKey: 'categories'),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.pushReplacementNamed(context, '/');
          }
        },
        child: SafeArea(
          child: Column(
            children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            Navigator.pushReplacementNamed(context, '/');
                          }
                        },
                        icon: const Icon(Icons.chevron_left, size: 28),
                        style: IconButton.styleFrom(backgroundColor: Colors.grey.shade100),
                      ),
                      const SizedBox(width: 12),
                      const Text("Categories", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  IconButton(
                    onPressed: _showFilterDrawer,
                    icon: const Icon(Icons.tune),
                    style: IconButton.styleFrom(side: BorderSide(color: Colors.grey.shade100)),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Colors.grey, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(child: TextField(decoration: InputDecoration(hintText: "Search categories...", border: InputBorder.none, hintStyle: TextStyle(fontSize: 14)))),
                    const Icon(Icons.mic, color: Colors.grey, size: 20),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(8)),
                      child: const Text("Search", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),

            // View Mode display
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Row(
                children: [
                  Icon(viewType == "grid" ? Icons.grid_view : Icons.list, size: 18, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text(viewType == "grid" ? "Grid View" : "List View", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  const Text("Sort: ", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text(sortBy == "default" ? "Default" : sortBy.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Divider(height: 1),

            // Main panes
            Expanded(
              child: Row(
                children: [
                  // Sidebar
                  Container(
                    width: 85,
                    color: Colors.grey.shade50,
                    child: ListView.builder(
                      itemCount: mainCategories.length,
                      itemBuilder: (context, idx) {
                        final cat = mainCategories[idx];
                        final active = selectedMainId == cat.id;
                        return GestureDetector(
                          onTap: () {
                            setState(() => selectedMainId = cat.id);
                            _fetchCategories(cat.id);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: active ? Colors.white : Colors.transparent,
                              border: Border(
                                left: BorderSide(color: active ? Colors.orange : Colors.transparent, width: 4),
                                bottom: BorderSide(color: Colors.grey.shade100, width: 1),
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 44, height: 44,
                                  decoration: BoxDecoration(color: active ? cat.bgColor : Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [if(!active) const BoxShadow(color: Colors.black12, blurRadius: 2)]),
                                  child: Icon(cat.icon, color: active ? cat.color : Colors.grey, size: 24),
                                ),
                                const SizedBox(height: 6),
                                Text(cat.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: active ? Colors.black : Colors.grey)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Content Area
                  Expanded(
                    child: isLoading 
                      ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                      : sortedSections.isEmpty
                        ? const Center(child: Text("No categories found"))
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: sortedSections.length,
                            itemBuilder: (context, idx) {
                              final section = sortedSections[idx];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 32.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.only(left: 10),
                                      decoration: const BoxDecoration(border: Border(left: BorderSide(color: Colors.orange, width: 4))),
                                      child: Text(section['title'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(height: 16),
                                    viewType == "grid" 
                                      ? GridView.builder(
                                          shrinkWrap: true,
                                          physics: const NeverScrollableScrollPhysics(),
                                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 15, crossAxisSpacing: 10, childAspectRatio: 0.8),
                                          itemCount: (section['items'] as List).length,
                                          itemBuilder: (context, iidx) => _buildGridItem((section['items'] as List)[iidx]),
                                        )
                                      : ListView.builder(
                                          shrinkWrap: true,
                                          physics: const NeverScrollableScrollPhysics(),
                                          itemCount: (section['items'] as List).length,
                                          itemBuilder: (context, iidx) => _buildListItem((section['items'] as List)[iidx]),
                                        ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildGridItem(Map<String, dynamic> item) {
    String image = item['image'];
    if (image.startsWith('lib/')) {
       // Local image handling would happen here with Image.asset
       // But for data consistency I'll use network fallbacks for specific items if assets aren't bundled.
    }
    
    return Column(
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImageUtils.buildImage(image, fit: BoxFit.cover, errorWidget: const Icon(Icons.image)),
          ),
        ),
        const SizedBox(height: 4),
        Text(item['name'], textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, height: 1.2)),
      ],
    );
  }

  Widget _buildListItem(Map<String, dynamic> item) {
    String image = item['image'];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.grey.shade50.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ImageUtils.buildImage(image, fit: BoxFit.cover, errorWidget: const Icon(Icons.image, size: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                Text("Explore ${item['name']}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
        ],
      ),
    );
  }
}
