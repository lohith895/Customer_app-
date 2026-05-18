import 'dart:async';
import 'package:flutter/material.dart';

class HeroCarousel extends StatefulWidget {
  final List banners;
  final Function(dynamic banner)? onBannerClick;

  const HeroCarousel({
    super.key,
    required this.banners,
    this.onBannerClick,
  });

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  int activeIndex = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();

    /// Auto slide (same as React setInterval)
    if (widget.banners.length > 1) {
      timer = Timer.periodic(const Duration(milliseconds: 4500), (t) {
        setState(() {
          activeIndex = (activeIndex + 1) % widget.banners.length;
        });
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void handleTap() {
    if (widget.onBannerClick != null) {
      widget.onBannerClick!(widget.banners[activeIndex]);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return Container(
        height: 148,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Colors.orange, Colors.amber],
          ),
        ),
      );
    }

    final banner = widget.banners[activeIndex];

    return Column(
      children: [
        /// MAIN BANNER
        GestureDetector(
          onTap: handleTap,
          child: Container(
            height: 148,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              image: DecorationImage(
                image: NetworkImage(banner['image'] ?? ""),
                fit: BoxFit.cover,
              ),
            ),
            child: Stack(
              children: [
                /// Gradient overlay (same as React)
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [
                        Color.fromARGB(180, 0, 0, 0),
                        Color.fromARGB(50, 0, 0, 0),
                        Colors.transparent
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),

                /// CONTENT
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// Badge
                      if (banner['badge'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            banner['badge'],
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ),

                      const SizedBox(height: 6),

                      /// Title
                      Text(
                        banner['title'] ?? "",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                      ),

                      /// Subtitle
                      if (banner['subtitle'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            banner['subtitle'],
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ),

                      const SizedBox(height: 8),

                      /// Button
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Shop Now →",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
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
        ),

        /// DOT INDICATORS
        if (widget.banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.banners.length, (index) {
                final isActive = index == activeIndex;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      activeIndex = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: isActive ? 18 : 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.orange
                          : Colors.orange.shade200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}
