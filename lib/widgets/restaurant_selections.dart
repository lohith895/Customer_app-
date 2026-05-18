import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class RestaurantSelections extends StatefulWidget {
  final List<dynamic> options;
  final Function(Map<String, List<dynamic>>) onSelectionChange;
  final Map<String, List<dynamic>> initialSelections;

  const RestaurantSelections({
    super.key,
    required this.options,
    required this.onSelectionChange,
    this.initialSelections = const {},
  });

  @override
  State<RestaurantSelections> createState() => _RestaurantSelectionsState();
}

class _RestaurantSelectionsState extends State<RestaurantSelections> {
  late Map<String, List<dynamic>> selections;

  @override
  void initState() {
    super.initState();
    selections = Map.from(widget.initialSelections);
    // Initialize required options
    for (var group in widget.options) {
      if (group['required'] == true && !selections.containsKey(group['name'])) {
        if (group['options'] != null && (group['options'] as List).isNotEmpty) {
          selections[group['name']] = [group['options'][0]];
        }
      }
    }
  }

  void _toggleOption(dynamic group, dynamic option) {
    final groupName = group['name'].toString();
    final isMultiple = (group['maxSelections'] ?? 1) > 1;
    final max = group['maxSelections'] ?? 1;

    setState(() {
      final current = selections[groupName] ?? [];
      final exists = current.any((o) => o['name'] == option['name']);

      if (exists) {
        // Remove if not required or if multiple selections are allowed
        if (group['required'] != true || current.length > (group['minSelections'] ?? 1)) {
          current.removeWhere((o) => o['name'] == option['name']);
        }
      } else {
        if (isMultiple) {
          if (current.length < max) {
            current.add(option);
          }
        } else {
          selections[groupName] = [option];
        }
      }
      
      if (current.isEmpty) {
        selections.remove(groupName);
      } else {
        selections[groupName] = current;
      }
    });

    widget.onSelectionChange(selections);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.options.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.options.map((group) {
        final groupName = group['name'].toString();
        final isRequired = group['required'] == true;
        final max = group['maxSelections'] ?? 1;
        final current = selections[groupName] ?? [];

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(groupName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      if (isRequired)
                        const Text("Required", style: TextStyle(color: Color(0xFFF97316), fontSize: 10, fontWeight: FontWeight.bold))
                      else
                        Text("Select up to $max", style: const TextStyle(color: Colors.grey, fontSize: 10)),
                    ],
                  ),
                  if (current.isNotEmpty && !isRequired)
                    TextButton(
                      onPressed: () => setState(() => selections.remove(groupName)),
                      child: const Text("Clear", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ... (group['options'] as List).map((opt) {
                final isSelected = current.any((o) => o['name'] == opt['name']);
                final price = double.tryParse(opt['price']?.toString() ?? "0") ?? 0.0;

                return InkWell(
                  onTap: () => _toggleOption(group, opt),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: max > 1 ? BoxShape.rectangle : BoxShape.circle,
                            borderRadius: max > 1 ? BorderRadius.circular(4) : null,
                            border: Border.all(color: isSelected ? const Color(0xFFF97316) : const Color(0xFFCBD5E1), width: 2),
                            color: isSelected ? const Color(0xFFF97316) : Colors.transparent,
                          ),
                          child: isSelected ? const Icon(LucideIcons.check, size: 12, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(opt['name'], style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))),
                        if (price > 0)
                          Text("+\$${price.toStringAsFixed(2)}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      }).toList(),
    );
  }
}
