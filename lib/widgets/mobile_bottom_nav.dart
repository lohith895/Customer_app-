import 'package:flutter/material.dart';

class NavItem {
  final String key;
  final String label;
  final String path;
  final IconData icon;
  final IconData activeIcon;

  const NavItem({
    required this.key,
    required this.label,
    required this.path,
    required this.icon,
    required this.activeIcon,
  });
}

const List<NavItem> storeNavItems = [
  NavItem(
    key: 'home',
    label: 'Home',
    path: '/',
    icon: Icons.home_outlined,
    activeIcon: Icons.home,
  ),
  NavItem(
    key: 'categories',
    label: 'Categories',
    path: '/categories',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
  ),
  // NavItem(
  //   key: 'explore',
  //   label: 'Explore',
  //   path: '/explore',
  //   icon: Icons.workspace_premium_outlined,
  //   activeIcon: Icons.workspace_premium,
  // ),
  NavItem(
    key: 'stores',
    label: 'Stores',
    path: '/suppliers',
    icon: Icons.storefront_outlined,
    activeIcon: Icons.storefront,
  ),
  NavItem(
    key: 'profile',
    label: 'Account',
    path: '/account/profile',
    icon: Icons.person_outline,
    activeIcon: Icons.person,
  ),
];

class MobileBottomNav extends StatelessWidget {
  final List<NavItem> items;
  final String? activeKey;

  const MobileBottomNav({
    super.key,
    this.items = storeNavItems,
    this.activeKey,
  });

  bool _isItemActive(NavItem item, String? currentPath) {
    if (activeKey != null) {
      return item.key == activeKey;
    }
    if (item.path == '/') {
      return currentPath == '/';
    }
    return currentPath == item.path || (currentPath?.startsWith('${item.path}/') ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = ModalRoute.of(context)?.settings.name;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A), // rgba(15,23,42,0.06)
            blurRadius: 20,
            offset: Offset(0, -6),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: items.map((item) {
              final isActive = _isItemActive(item, currentPath);

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    // Prevent pushing the same route
                    if (isActive) return;

                    switch (item.key) {
                      case 'profile':
                        Navigator.pushReplacementNamed(context, '/account/profile');
                        break;
                      default:
                        // Uses replacement for bottom nav tabs typically
                        Navigator.pushReplacementNamed(context, item.path);
                        break;
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isActive ? item.activeIcon : item.icon,
                          size: 22,
                          color: isActive ? Colors.orange.shade500 : Colors.blueGrey.shade400,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                            color: isActive ? Colors.orange.shade500 : Colors.blueGrey.shade400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 3,
                          width: 3,
                          decoration: BoxDecoration(
                            color: isActive ? Colors.orange.shade500 : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
