import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../routes/app_route_names.dart';

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({super.key, this.selectedIndex = 0});

  final int selectedIndex;

  static const List<(String, IconData, String?)> _items = [
    ('Início', Icons.home_rounded, AppRouteNames.home),
    ('Amigos', Icons.people_outline_rounded, null),
    ('Desafios', Icons.emoji_events_outlined, null),
    ('Eventos', Icons.calendar_month_outlined, null),
    ('Perfil', Icons.person_outline_rounded, AppRouteNames.profile),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 76,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: Row(
          children: [
            for (int index = 0; index < _items.length; index++)
              Expanded(
                child: _NavigationItem(
                  label: _items[index].$1,
                  icon: _items[index].$2,
                  selected: index == selectedIndex,
                  enabled: _items[index].$3 != null,
                  onTap: _items[index].$3 == null || index == selectedIndex
                      ? null
                      : () => Get.offAllNamed<void>(_items[index].$3!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color itemColor = selected
        ? AppColors.primaryLight
        : AppColors.textMuted;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: itemColor),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: itemColor,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
