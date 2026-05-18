import 'package:flutter/material.dart';

class ProductSkeleton extends StatelessWidget {
  const ProductSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 120,
      color: Colors.grey[300],
    );
  }
}
