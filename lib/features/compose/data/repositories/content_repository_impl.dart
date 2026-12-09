import '../../../../core/error/failure.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/result/result.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/domain/entities/tap_target.dart';
import '../../domain/repositories/content_repository.dart';
import '../sources/content_remote_source.dart';

final class ContentRepositoryImpl implements ContentRepository {
  const ContentRepositoryImpl(this._remote);

  final ContentRemoteSource _remote;

  @override
  Future<Result<List<ContentItem>>> search(
    ContentKind kind,
    ContentLanguage language,
    String query,
  ) => _guard(() => _remote.search(kind, language, query));

  @override
  Future<Result<ContentPair>> pair(
    ContentKind kind,
    ContentLanguage language,
    ContentItem item,
  ) => _guard(() => _remote.pair(kind, language, item));

  @override
  Future<Result<Map<String, String>>> previewData(TapTarget target) =>
      _guard(() => _remote.previewData(target));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on ApiException catch (e) {
      return FailureResult(e.toFailure());
    } on FormatException {
      return const FailureResult(Failure(FailureKind.server));
    }
  }
}
