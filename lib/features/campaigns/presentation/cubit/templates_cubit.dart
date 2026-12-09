import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/repositories/campaign_repositories.dart';

enum TemplateAction { deleted }

final class TemplatesState {
  const TemplatesState({
    this.items = const Loading(),
    this.deleting = const {},
    this.notice,
  });

  final Load<List<NotificationTemplate>> items;

  /// Ids being deleted right now.
  final Set<String> deleting;

  /// The last delete's outcome, shown once.
  final ActionNotice? notice;
}

/// The saved templates, newest first, and deleting them. Refreshes in place
/// when this app saves or deletes a template, since the page stays alive in
/// its tab.
class TemplatesCubit extends Cubit<TemplatesState> {
  TemplatesCubit(this._repository) : super(const TemplatesState()) {
    _changes = _repository.changes.listen((_) => unawaited(refresh()));
  }

  final TemplateRepository _repository;
  late final StreamSubscription<void> _changes;
  int _noticeId = 0;

  /// Bumped on every fetch so an older response can't overwrite a newer one.
  int _generation = 0;

  /// Loads (or reloads) behind a spinner.
  Future<void> load() async {
    emit(TemplatesState(deleting: state.deleting, notice: state.notice));
    await refresh();
  }

  /// Reloads in place: the list on screen stays until the new one arrives,
  /// and stays if it can't be fetched.
  Future<void> refresh() async {
    final generation = ++_generation;
    final result = await _repository.all();
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Success(:final value):
        emit(_withItems(Loaded(value)));
      case FailureResult(:final failure):
        if (state.items is! Loaded<List<NotificationTemplate>>) {
          emit(_withItems(LoadFailed(failure)));
        }
    }
  }

  TemplatesState _withItems(Load<List<NotificationTemplate>> items) =>
      TemplatesState(
        items: items,
        deleting: state.deleting,
        notice: state.notice,
      );

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  Future<void> delete(String id) async {
    if (state.deleting.contains(id)) return;
    emit(
      TemplatesState(
        items: state.items,
        deleting: {...state.deleting, id},
        notice: state.notice,
      ),
    );
    final result = await _repository.delete(id);
    if (isClosed) return;
    final deleting = {...state.deleting}..remove(id);
    switch (result) {
      case Success():
        emit(
          TemplatesState(
            items: switch (state.items) {
              Loaded(:final value) => Loaded([
                for (final template in value)
                  if (template.id != id) template,
              ]),
              final other => other,
            },
            deleting: deleting,
            notice: ActionNotice.success(++_noticeId, TemplateAction.deleted),
          ),
        );
      case FailureResult(:final failure):
        emit(
          TemplatesState(
            items: state.items,
            deleting: deleting,
            notice: ActionNotice.failed(++_noticeId, failure),
          ),
        );
    }
  }
}
