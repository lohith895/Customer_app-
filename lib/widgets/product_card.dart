import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class ProductCard extends StatelessWidget {
  final dynamic product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final imagePath = ImageUtils.extractImageUrl(product);
    return Container(
      width: 110,
      margin: const EdgeInsets.only(right: 10),
      child: Column(
        children: [
          ImageUtils.buildImage(
            imagePath,
            height: 100,
            fit: BoxFit.cover,
          ),
          Text(product['name'] ?? ""),
          Text("₹${product['price'] ?? 0}"),
        ],
      ),
    );
  }
}
