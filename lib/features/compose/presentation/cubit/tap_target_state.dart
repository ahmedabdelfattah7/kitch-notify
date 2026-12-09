part of 'tap_target_cubit.dart';

/// Looking up the picked item's version in the other language.
enum PairingStatus { none, finding, done, failed }

/// The push data the current destination becomes.
sealed class PayloadPreview {
  const PayloadPreview();
}

final class PayloadPreviewLoading extends PayloadPreview {
  const PayloadPreviewLoading();
}

final class PayloadPreviewReady extends PayloadPreview {
  const PayloadPreviewReady(this.data);

  final Map<String, String> data;
}

final class PayloadPreviewFailed extends PayloadPreview {
  const PayloadPreviewFailed(this.failure);

  final Failure failure;
}

const Object _keep = Object();

/// The "When tapped, open" choice being built.
final class TapTargetState {
  const TapTargetState({
    this.destination = TapDestination.home,
    this.opensList = false,
    this.en,
    this.ar,
    this.pairing = PairingStatus.none,
    this.preview = const PayloadPreviewLoading(),
  });

  final TapDestination destination;

  /// For content destinations: open the list screen instead of one item.
  final bool opensList;
  final ContentItem? en;
  final ContentItem? ar;
  final PairingStatus pairing;
  final PayloadPreview preview;

  bool get hasPick => en != null || ar != null;

  ContentItem? pickIn(ContentLanguage language) =>
      language == ContentLanguage.en ? en : ar;

  /// What gets sent: picks are ignored while the list is chosen.
  TapTarget get target => opensList
      ? TapTarget(destination)
      : TapTarget(destination, en: en, ar: ar);

  /// Ready to send: fixed screens and lists always, one item once picked.
  bool get isComplete =>
      destination.contentKind == null || opensList || hasPick;

  /// The language with no version, once the other one has been looked up.
  ContentLanguage? get missingLanguage {
    if (opensList || !hasPick || pairing == PairingStatus.finding) return null;
    if (en == null) return ContentLanguage.en;
    if (ar == null) return ContentLanguage.ar;
    return null;
  }

  TapTargetState copyWith({
    TapDestination? destination,
    bool? opensList,
    Object? en = _keep,
    Object? ar = _keep,
    PairingStatus? pairing,
    PayloadPreview? preview,
  }) => TapTargetState(
    destination: destination ?? this.destination,
    opensList: opensList ?? this.opensList,
    en: identical(en, _keep) ? this.en : en as ContentItem?,
    ar: identical(ar, _keep) ? this.ar : ar as ContentItem?,
    pairing: pairing ?? this.pairing,
    preview: preview ?? this.preview,
  );
}
