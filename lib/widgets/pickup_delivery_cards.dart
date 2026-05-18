import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class PickupDeliveryCards extends StatelessWidget {
  const PickupDeliveryCards({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        /// PICKUP CARD
        Expanded(
          child: GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, "/pickup");
            },
            child: _buildCard(
              image: "uploads/pickup_image.jpeg",
              title: "Pickup at\nstore",
            ),
          ),
        ),

        const SizedBox(width: 10),

        /// DELIVERY CARD
        Expanded(
          child: GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, "/delivery");
            },
            child: _buildCard(
              image: "uploads/delivery_image.jpeg",
              title: "Delivery to\nyour home",
            ),
          ),
        ),
      ],
    );
  }

  /// 🔥 Reusable Card UI (matches your React design)
  Widget _buildCard({
    required String image,
    required String title,
  }) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            /// BACKGROUND IMAGE
            Positioned.fill(
              child: ImageUtils.buildImage(
                image,
                fit: BoxFit.cover,
                errorWidget: Container(color: Colors.grey[300]),
              ),
            ),

            /// GRADIENT OVERLAY (same feel as React)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.7),
                      Colors.black.withValues(alpha: 0.2),
                      Colors.transparent,
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            /// TEXT + BUTTON
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  /// BUTTON
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      "Shop Now →",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
