import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import 'sidebar_palette.dart';

/// One navigation row in the side panel. Collapses to an icon-only tile with
/// a tooltip in rail mode.
class SideNavItem extends StatelessWidget {
  const SideNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : SidebarPalette.itemText;

    final row = Row(
      mainAxisAlignment: collapsed
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: foreground),
        if (!collapsed) ...[
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      // The node wraps the InkWell so it keeps the tap and focus actions;
      // only the visual content below is excluded (the label replaces it).
      child: Semantics(
        container: true,
        selected: selected,
        button: true,
        label: label,
        child: Material(
          color: selected ? AppColors.primaryStrong : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            hoverColor: SidebarPalette.itemHover,
            child: ExcludeSemantics(
              child: Tooltip(
                message: collapsed ? label : '',
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: row,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
