import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class FeatureOverviewTile extends StatelessWidget {
  const FeatureOverviewTile({
    required this.label,
    required this.assetPath,
    super.key,
  });

  final String label;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEFEFEF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ImageUtils.buildImage(
            assetPath,
            height: 56,
            width: 56,
            fit: BoxFit.contain,
            errorWidget: const SizedBox(
              height: 56,
              width: 56,
              child: Icon(
                Icons.image_outlined,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F1F1F),
            ),
          ),
        ],
      ),
    );
  }
}
