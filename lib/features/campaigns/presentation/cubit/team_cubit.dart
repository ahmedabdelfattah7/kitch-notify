import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/result/result.dart';
import '../../../session/domain/entities/member.dart';
import '../../domain/entities/team_member.dart';
import '../../domain/repositories/campaign_repositories.dart';

enum TeamAction { added, roleChanged, removed }

final class TeamState {
  const TeamState({
    this.members = const Loading(),
    this.busy = const {},
    this.adding = false,
    this.notice,
  });

  final Load<List<TeamMember>> members;

  /// Emails being changed or removed right now.
  final Set<String> busy;
  final bool adding;

  /// The last action's outcome, shown once.
  final ActionNotice? notice;

  TeamState copyWith({
    Load<List<TeamMember>>? members,
    Set<String>? busy,
    bool? adding,
    ActionNotice? notice,
  }) => TeamState(
    members: members ?? this.members,
    busy: busy ?? this.busy,
    adding: adding ?? this.adding,
    notice: notice ?? this.notice,
  );
}

/// The team allowlist: who may sign in, and who is an admin.
class TeamCubit extends Cubit<TeamState> {
  TeamCubit(this._repository) : super(const TeamState());

  final TeamRepository _repository;
  int _noticeId = 0;

  Future<void> load() async {
    emit(state.copyWith(members: const Loading()));
    final result = await _repository.all();
    if (isClosed) return;
    emit(
      state.copyWith(
        members: switch (result) {
          Success(:final value) => Loaded(value),
          FailureResult(:final failure) => LoadFailed(failure),
        },
      ),
    );
  }

  /// Adds someone, or changes their role. Returns whether it worked, so
  /// the add form can clear itself.
  Future<bool> add({
    required String email,
    required MemberRole role,
    String? name,
  }) async {
    if (state.adding) return false;
    emit(state.copyWith(adding: true));
    final result = await _repository.save(
      email: email.trim().toLowerCase(),
      role: role,
      name: name?.trim().isEmpty ?? true ? null : name!.trim(),
    );
    if (isClosed) return false;
    switch (result) {
      case Success(:final value):
        emit(
          TeamState(
            members: _upsert(value),
            busy: state.busy,
            notice: ActionNotice.success(++_noticeId, TeamAction.added),
          ),
        );
        return true;
      case FailureResult(:final failure):
        emit(
          TeamState(
            members: state.members,
            busy: state.busy,
            notice: ActionNotice.failed(++_noticeId, failure),
          ),
        );
        return false;
    }
  }

  Future<void> changeRole(TeamMember member, MemberRole role) async {
    if (state.busy.contains(member.email) || member.role == role) return;
    emit(state.copyWith(busy: {...state.busy, member.email}));
    final result = await _repository.save(
      email: member.email,
      role: role,
      name: member.name,
    );
    if (isClosed) return;
    final busy = {...state.busy}..remove(member.email);
    emit(switch (result) {
      Success(:final value) => TeamState(
        members: _upsert(value),
        busy: busy,
        adding: state.adding,
        notice: ActionNotice.success(++_noticeId, TeamAction.roleChanged),
      ),
      FailureResult(:final failure) => TeamState(
        members: state.members,
        busy: busy,
        adding: state.adding,
        notice: ActionNotice.failed(++_noticeId, failure),
      ),
    });
  }

  Future<void> remove(TeamMember member) async {
    if (state.busy.contains(member.email)) return;
    emit(state.copyWith(busy: {...state.busy, member.email}));
    final result = await _repository.remove(member.email);
    if (isClosed) return;
    final busy = {...state.busy}..remove(member.email);
    emit(switch (result) {
      Success() => TeamState(
        members: switch (state.members) {
          Loaded(:final value) => Loaded([
            for (final other in value)
              if (other.email != member.email) other,
          ]),
          final other => other,
        },
        busy: busy,
        adding: state.adding,
        notice: ActionNotice.success(++_noticeId, TeamAction.removed),
      ),
      FailureResult(:final failure) => TeamState(
        members: state.members,
        busy: busy,
        adding: state.adding,
        notice: ActionNotice.failed(++_noticeId, failure),
      ),
    });
  }

  /// The list with [member] added or replaced, sorted by email like the API.
  Load<List<TeamMember>> _upsert(TeamMember member) => switch (state.members) {
    Loaded(:final value) => Loaded(
      [
        for (final other in value)
          if (other.email != member.email) other,
        member,
      ]..sort((a, b) => a.email.compareTo(b.email)),
    ),
    final other => other,
  };
}
