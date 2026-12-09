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

/// The saved templates, newest first, and deleting them.
class TemplatesCubit extends Cubit<TemplatesState> {
  TemplatesCubit(this._repository) : super(const TemplatesState());

  final TemplateRepository _repository;
  int _noticeId = 0;

  Future<void> load() async {
    emit(TemplatesState(notice: state.notice));
    final result = await _repository.all();
    if (isClosed) return;
    emit(
      TemplatesState(
        notice: state.notice,
        items: switch (result) {
          Success(:final value) => Loaded(value),
          FailureResult(:final failure) => LoadFailed(failure),
        },
      ),
    );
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
