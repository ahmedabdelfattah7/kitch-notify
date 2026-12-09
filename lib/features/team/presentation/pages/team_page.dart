import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/team_member.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/cubit/team_cubit.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../../session/domain/entities/member.dart';
import '../../../session/presentation/cubit/session_cubit.dart';

/// Who may sign in, and who is an admin. Admins only (the router guards it).
class TeamPage extends StatelessWidget {
  const TeamPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => TeamCubit(context.read<TeamRepository>())..load(),
    child: const TeamView(),
  );
}

class TeamView extends StatelessWidget {
  const TeamView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TeamCubit>();
    final me = context.select<SessionCubit, String>(
      (cubit) => switch (cubit.state) {
        SessionSignedIn(:final member) => member.email.toLowerCase(),
        _ => '',
      },
    );
    return BlocConsumer<TeamCubit, TeamState>(
      listenWhen: (previous, current) =>
          previous.notice?.id != current.notice?.id,
      listener: (context, state) {
        switch (state.notice) {
          case ActionNotice(failure: final failure?):
            showErrorSnackbar(context, l10n.campaignFailure(failure));
          case ActionNotice(kind: final kind):
            showSuccessSnackbar(context, switch (kind) {
              TeamAction.added => l10n.memberSaved,
              TeamAction.roleChanged => l10n.memberRoleChanged,
              _ => l10n.memberRemoved,
            });
          case null:
            break;
        }
      },
      builder: (context, state) => PageBody(
        maxWidth: 880,
        children: [
          PageHeading(title: l10n.navTeam, subtitle: l10n.teamIntro),
          const SizedBox(height: 24),
          _AddMemberCard(adding: state.adding),
          const SizedBox(height: 20),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: switch (state.members) {
              Loading() => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              LoadFailed(:final failure) => ListMessage(
                icon: Icons.cloud_off_outlined,
                message: l10n.campaignFailure(failure),
                actionLabel: l10n.retry,
                onAction: cubit.load,
                isError: true,
              ),
              Loaded(:final value) => Column(
                children: [
                  for (final (index, member) in value.indexed) ...[
                    if (index > 0) const Divider(height: 1),
                    _MemberTile(
                      key: ValueKey(member.email),
                      member: member,
                      isMe: member.email.toLowerCase() == me,
                      busy: state.busy.contains(member.email),
                    ),
                  ],
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _AddMemberCard extends StatefulWidget {
  const _AddMemberCard({required this.adding});

  final bool adding;

  @override
  State<_AddMemberCard> createState() => _AddMemberCardState();
}

class _AddMemberCardState extends State<_AddMemberCard> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  MemberRole _role = MemberRole.sender;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.adding || !_formKey.currentState!.validate()) return;
    final added = await context.read<TeamCubit>().add(
      email: _email.text,
      role: _role,
      name: _name.text,
    );
    if (!added || !mounted) return;
    _email.clear();
    _name.clear();
    setState(() => _role = MemberRole.sender);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.addMemberTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                l10n.addMemberHelp,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      // An address is Latin-only: left to right in Arabic too.
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      maxLength: 254,
                      decoration: InputDecoration(
                        labelText: l10n.memberEmail,
                        counterText: '',
                      ),
                      validator: (value) =>
                          _emailPattern.hasMatch(value?.trim() ?? '')
                          ? null
                          : l10n.memberEmailInvalid,
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextFormField(
                      controller: _name,
                      maxLength: 80,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: l10n.memberNameOptional,
                        counterText: '',
                      ),
                    ),
                  ),
                  _RolePicker(
                    label: l10n.memberRole,
                    value: _role,
                    onChanged: (role) => setState(() => _role = role),
                  ),
                  FilledButton.icon(
                    onPressed: widget.adding ? null : _submit,
                    icon: widget.adding
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: Text(l10n.addMember),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RolePicker extends StatelessWidget {
  const _RolePicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// What screen readers call it: "Role", or "Role for Sara" in a row.
  final String label;
  final MemberRole value;
  final ValueChanged<MemberRole>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: label,
      child: DropdownButton<MemberRole>(
        value: value,
        onChanged: onChanged == null
            ? null
            : (role) {
                if (role != null) onChanged!(role);
              },
        items: [
          DropdownMenuItem(
            value: MemberRole.sender,
            child: Text(l10n.roleSender),
          ),
          DropdownMenuItem(
            value: MemberRole.admin,
            child: Text(l10n.roleAdmin),
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    super.key,
    required this.member,
    required this.isMe,
    required this.busy,
  });

  final TeamMember member;
  final bool isMe;
  final bool busy;

  Future<void> _confirmRemove(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TeamCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeMemberTitle),
        content: Text(l10n.removeMemberBody(member.email)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.remove(member);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locked = member.bootstrap;
    final name = member.name;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            foregroundColor: AppColors.primary,
            child: Text((name ?? member.email).characters.first.toUpperCase()),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe
                      ? l10n.memberYou(name ?? member.email)
                      : name ?? member.email,
                  style: theme.textTheme.titleSmall,
                ),
                if (name != null)
                  Text(
                    member.email,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (locked)
                  Text(
                    l10n.memberBootstrap,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            _RolePicker(
              label: l10n.memberRoleOf(member.name ?? member.email),
              value: member.role,
              // Like removing yourself, the API refuses it (cannot_change_self).
              onChanged: locked || isMe
                  ? null
                  : (role) =>
                        context.read<TeamCubit>().changeRole(member, role),
            ),
            const SizedBox(width: 8),
            IconButton(
              // Named even while disabled, so it isn't announced blank.
              tooltip: l10n.removeNamed(member.name ?? member.email),
              onPressed: locked || isMe ? null : () => _confirmRemove(context),
              icon: const Icon(Icons.person_remove_outlined),
            ),
          ],
        ],
      ),
    );
  }
}
