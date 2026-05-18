import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class StoreCard extends StatelessWidget {
  final dynamic store;

  const StoreCard({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final imagePath = ImageUtils.extractImageUrl(store);
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 10),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ImageUtils.buildImage(
              imagePath,
              height: 100,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 5),
          Text(store['name'] ?? "Store"),
          Text("${store['distance'] ?? 0} km away"),
        ],
      ),
    );
  }
}
