import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../session/domain/entities/member.dart';
import '../../../session/presentation/cubit/session_cubit.dart';
import 'sidebar_palette.dart';

/// Bottom of the side panel: the signed-in member and a sign-out button.
/// Signing out only tells the session; the router then shows the login page.
class SidebarFooter extends StatelessWidget {
  const SidebarFooter({super.key, required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final member = context.select<SessionCubit, Member?>(
      (cubit) => switch (cubit.state) {
        SessionSignedIn(:final member) => member,
        _ => null,
      },
    );
    final name = member?.name ?? '';
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final signOut = IconButton(
      onPressed: context.read<SessionCubit>().signOut,
      tooltip: l10n.logout,
      icon: const Icon(Icons.logout, size: 20),
      color: SidebarPalette.itemText,
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: SidebarPalette.divider)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: collapsed
            ? Column(
                children: [
                  _Avatar(initial: initial),
                  const SizedBox(height: 8),
                  signOut,
                ],
              )
            : Row(
                children: [
                  _Avatar(initial: initial),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (member != null)
                          Text(
                            switch (member.role) {
                              MemberRole.admin => l10n.roleAdmin,
                              MemberRole.sender => l10n.roleSender,
                            },
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: SidebarPalette.itemText,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  signOut,
                ],
              ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
