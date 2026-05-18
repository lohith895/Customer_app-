import 'package:flutter/material.dart';
import 'mobile_home/mobile_home_components.dart';

class NewStoresSection extends StatelessWidget {
  final List<dynamic> allBusinesses;

  const NewStoresSection({super.key, required this.allBusinesses});

  @override
  Widget build(BuildContext context) {
    if (allBusinesses.isEmpty) return const SizedBox.shrink();

    // Sort by createdAt or just take the latest 5
    final sortedStores = List.from(allBusinesses);
    sortedStores.sort((a, b) {
      final dateA = a['createdAt'] != null ? DateTime.tryParse(a['createdAt'].toString()) : null;
      final dateB = b['createdAt'] != null ? DateTime.tryParse(b['createdAt'].toString()) : null;
      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA);
    });

    final newStores = sortedStores.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "New on Ai1",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: newStores.length,
            itemBuilder: (context, index) {
              final store = newStores[index];
              return StoreCard(
                store: store,
                onClick: (biz) => Navigator.pushNamed(context, '/restaurant/${biz['_id']}'),
              );
            },
          ),
        ),
      ],
    );
  }
}
