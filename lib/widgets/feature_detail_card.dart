import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

import '../models/feature_detail_item.dart';
import '../utils/app_constants.dart';
import 'section_card.dart';

class FeatureDetailCard extends StatelessWidget {
  const FeatureDetailCard({
    required this.item,
    super.key,
  });

  final FeatureDetailItem item;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ImageUtils.buildImage(
              item.assetPath,
              height: 176,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: Container(
                height: 176,
                color: const Color(0xFFF1F5F9),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.image_outlined,
                  color: Color(0xFF94A3B8),
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            item.title,
            style: const TextStyle(
              fontSize: 18,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: AppConstants.headingTextColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item.description,
            style: const TextStyle(
              fontSize: 15,
              height: 1.8,
              color: AppConstants.detailTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
