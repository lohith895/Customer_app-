import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class FloatingProductActionBar extends StatefulWidget {
  final String viewMode; // "image" or "list"
  final Function(String) onViewModeChanged;
  final VoidCallback onSortTap;
  final VoidCallback onFilterTap;
  final VoidCallback onOrderChatTap;
  final bool showTooltipInitially;

  const FloatingProductActionBar({
    super.key,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.onSortTap,
    required this.onFilterTap,
    required this.onOrderChatTap,
    this.showTooltipInitially = false,
  });

  @override
  State<FloatingProductActionBar> createState() => _FloatingProductActionBarState();
}

class _FloatingProductActionBarState extends State<FloatingProductActionBar> {
  late bool _showTooltip;

  @override
  void initState() {
    super.initState();
    _showTooltip = widget.showTooltipInitially;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) {
          return const SizedBox.shrink();
        }

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Tooltip
            if (_showTooltip)
              Positioned(
                bottom: 75, // Above the bar (60 height + some spacing)
                right: 0,
                child: _buildTooltip(),
              ),

            // Main Bar
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(35),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // View Mode Toggle
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _viewModeIcon(
                          LucideIcons.list,
                          widget.viewMode == 'list',
                          () => widget.onViewModeChanged('list'),
                        ),
                        _viewModeIcon(
                          LucideIcons.layoutGrid,
                          widget.viewMode == 'image',
                          () => widget.onViewModeChanged('image'),
                        ),
                      ],
                    ),
                  ),
                  
                  _verticalDivider(),

                  // Sort By
                  Expanded(
                    child: InkWell(
                      onTap: widget.onSortTap,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.arrowUpDown, size: 18, color: Color(0xFF1E293B)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Sort By",
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  _verticalDivider(),

                  // Filter
                  Expanded(
                    child: InkWell(
                      onTap: widget.onFilterTap,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.slidersHorizontal, size: 18, color: Color(0xFF1E293B)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Filter",
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Order via Chat Button
                  GestureDetector(
                    onTap: () {
                      setState(() => _showTooltip = false);
                      widget.onOrderChatTap();
                    },
                    child: Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFE85D04), Color(0xFFFF5200)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(35),
                          bottomRight: Radius.circular(35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.send, size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            "Order Chat",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTooltip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 250,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      "You also have an option to order via chat.",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _showTooltip = false),
                    child: const Icon(LucideIcons.x, color: Colors.white54, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                "Tap Order Chat for custom requests.",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        // Triangle/Tail
        Padding(
          padding: const EdgeInsets.only(right: 40),
          child: CustomPaint(
            size: const Size(20, 10),
            painter: _TrianglePainter(color: const Color(0xFF1E293B)),
          ),
        ),
      ],
    );
  }

  Widget _viewModeIcon(IconData icon, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1E293B) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: active ? Colors.white : const Color(0xFF64748B),
        ),
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      height: 30,
      width: 1,
      color: Colors.grey.shade200,
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width / 2, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
