import 'package:flutter/material.dart';
import '../utils/image_utils.dart';

class MobileAssetGalleryPage extends StatelessWidget {
  static const String routeName = '/asset-gallery';

  const MobileAssetGalleryPage({super.key});

  static const List<String> assets = [
    'uploads/Ai1_Logo.png',
    'uploads/aboutus.png',
    'uploads/atta-flours-sooji.png',
    'uploads/ayurvedic.jpg',
    'uploads/b2bupdate.png',
    'uploads/banana.avif',
    'uploads/bgImage.jpg',
    'uploads/bridge.avif',
    'uploads/cancel.webp',
    'uploads/category-clothing.jpeg',
    'uploads/category-grocery.jpeg',
    'uploads/category-pharmacy.jpg',
    'uploads/category-restaurant.jpeg',
    'uploads/ck.webp',
    'uploads/coffee.webp',
    'uploads/dals-pulses.jpg',
    'uploads/dals.jpg',
    'uploads/delivery.avif',
    'uploads/delivery_image.jpeg',
    'uploads/diabetes-care.png',
    'uploads/foodbanner.jpg',
    'uploads/footware.webp',
    'uploads/fruits.webp',
    'uploads/generic_image.jpeg',
    'uploads/generic_image.png',
    'uploads/grocerybanner.jpeg',
    'uploads/heart-care.jpeg',
    'uploads/history.avif',
    'uploads/history.png',
    'uploads/home.webp',
    'uploads/homebanner1.jpeg',
    'uploads/kathabook.png',
    'uploads/light.jpg',
    'uploads/location.jpg',
    'uploads/logo.jpg',
    'uploads/masala-spices.jpg',
    'uploads/med.webp',
    'uploads/medicinebanner.jpeg',
    'uploads/mess.webp',
    'uploads/order.webp',
    'uploads/otc-care.jpeg',
    'uploads/pay.avif',
    'uploads/person.jpg',
    'uploads/personal-care.jpeg',
    'uploads/pharmacitee_offer.jpg',
    'uploads/pickup_image.jpeg',
    'uploads/play.webp',
    'uploads/plogo.png',
    'uploads/products-banner.jpeg',
    'uploads/promo-phone.jpeg',
    'uploads/promo-tv.jpeg',
    'uploads/promo-watch.jpeg',
    'uploads/restaurant.webp',
    'uploads/review.jpeg',
    'uploads/rice-grains.jpeg',
    'uploads/rice.jpg',
    'uploads/searchp.png',
    'uploads/superm.webp',
    'uploads/supplements.jpg',
    'uploads/support.webp',
    'uploads/textile.webp',
    'uploads/track.webp',
    'uploads/veg.webp',
    'uploads/vitamins.jpg',
    'uploads/website.png',
    'uploads/whole.webp',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Asset Gallery", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.orange),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.8,
        ),
        itemCount: assets.length,
        itemBuilder: (context, index) {
          final asset = assets[index];
          final fileName = asset.split('/').last;
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: Colors.grey.shade100),
            ),
            clipBehavior: Clip.hardEdge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ImageUtils.buildImage(
                    asset,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    textAlign: Alignment.center.x == 0 ? TextAlign.center : TextAlign.left, // dummy logic to use textAlign
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
