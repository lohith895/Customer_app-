import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class CategoryCirclesRow extends StatefulWidget {
  final List<Map<String, dynamic>>? items;
  final String activeKey;
  final Function(String)? onCategorySelected;
  final bool isScrolled;

  const CategoryCirclesRow({
    super.key,
    this.items,
    this.activeKey = "all",
    this.onCategorySelected,
    this.isScrolled = false,
  });

  @override
  State<CategoryCirclesRow> createState() => _CategoryCirclesRowState();
}

class _CategoryCirclesRowState extends State<CategoryCirclesRow> {
  late String _activeKey;

  @override
  void initState() {
    super.initState();
    _activeKey = widget.activeKey;
  }

  @override
  void didUpdateWidget(CategoryCirclesRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeKey != oldWidget.activeKey) {
      setState(() => _activeKey = widget.activeKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items ?? constantCategories;

    if (widget.isScrolled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: items.map((item) {
              bool isActive = _activeKey == item['key'];
              return GestureDetector(
                onTap: () {
                  setState(() => _activeKey = item['key']);
                  if (widget.onCategorySelected != null) widget.onCategorySelected!(item['key']);
                  if (item['path'] != null) Navigator.pushNamed(context, item['path']);
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 24),
                  padding: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isActive ? const Color(0xFF0F172A) : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    item['label'] ?? "",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                      color: isActive ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: items.map((item) {
          bool isActive = _activeKey == item['key'];
          return GestureDetector(
            onTap: () {
              setState(() => _activeKey = item['key']);
              if (widget.onCategorySelected != null) widget.onCategorySelected!(item['key']);
              if (item['path'] != null) Navigator.pushNamed(context, item['path']);
            },
            child: Container(
              width: 50,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive ? Colors.orange : const Color(0xFFE2E8F0),
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: item['key'] == 'all'
                      ? Container(
                          color: isActive ? Colors.orange : const Color(0xFFFFF7ED),
                          child: Center(
                            child: Text(
                              "All",
                              style: TextStyle(
                                fontSize: 11, 
                                fontWeight: FontWeight.w800, 
                                color: isActive ? Colors.white : Colors.orange
                              ),
                            ),
                          ),
                        )
                      : ImageUtils.buildImage(
                          item['image'],
                          fit: BoxFit.cover,
                          errorWidget: Container(
                            color: Colors.orange, 
                            child: Center(
                              child: Text(
                                (item['label'] ?? "?")[0], 
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                              )
                            )
                          ),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['label'] ?? "",
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isActive ? Colors.orange : const Color(0xFF334155),
                    ),
                  )
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

const List<Map<String, dynamic>> constantCategories = [
  {"key": "all", "label": "All", "path": "/", "image": null},
  {"key": "grocery", "label": "Grocery", "path": "/products/category?type=grocery", "image": "uploads/category-grocery.jpeg"},
  {"key": "pharmacy", "label": "Medicine", "path": "/products/category?type=pharmacy", "image": "uploads/category-pharmacy.jpg"},
  {"key": "restaurant", "label": "Food", "path": "/products/category?type=restaurant", "image": "uploads/category-restaurant.jpeg"},
  {"key": "cloth", "label": "Fashion", "path": "/products/category?type=cloth", "image": "uploads/category-clothing.jpeg"},
];
