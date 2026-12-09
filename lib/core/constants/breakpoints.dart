/// Responsive layout breakpoints (logical pixels), shared with Kitch Cooks
/// Admin.
abstract final class Breakpoints {
  /// Up to this width the layout is compact / mobile.
  static const double mobile = 600;

  /// At or above this width the shell pins the side panel and auth screens
  /// switch to two panes.
  static const double desktop = 900;

  /// Content width (inside the shell) from which a campaign's details show
  /// the phone preview beside them.
  static const double detailSidePreview = 900;

  /// Content width (inside the shell) from which Compose shows the phone
  /// preview beside the form; the form needs more room than the details.
  static const double composeSidePreview = 1180;
}
