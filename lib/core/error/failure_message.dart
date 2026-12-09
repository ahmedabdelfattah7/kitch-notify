import '../../l10n/app_localizations.dart';
import 'failure.dart';

/// Maps a [Failure] to a localized, user-safe message.
extension FailureMessage on Failure {
  String message(AppLocalizations l10n) => switch (kind) {
    FailureKind.network => l10n.errorNetwork,
    FailureKind.unauthorized => l10n.errorUnauthorized,
    FailureKind.forbidden => l10n.errorForbidden,
    FailureKind.server => l10n.errorServer,
    FailureKind.popupBlocked => l10n.errorPopupBlocked,
    FailureKind.notFound ||
    FailureKind.validation ||
    FailureKind.conflict ||
    FailureKind.cancelled ||
    FailureKind.unknown => l10n.errorUnknown,
  };
}
