/// The compose form's rules, as pure functions returning typed errors. The
/// view maps them to localized text; the API checks the same limits again.
library;

/// Past this the title is likely cut off on the lock screen (a warning).
const int titleSoftLimit = 65;
const int titleMaxLength = 120;

/// Past this the message is likely cut off (a warning).
const int bodySoftLimit = 240;
const int bodyMaxLength = 1000;
const int imageUrlMaxLength = 1000;

/// A scheduled send must be at least this far ahead.
const Duration scheduleMinLead = Duration(minutes: 5);
const Duration scheduleMaxLead = Duration(days: 60);

enum TextError { empty, tooLong }

enum ImageUrlError { notHttps, tooLong }

enum SendAtError { missing, tooSoon, tooFar }

TextError? validateTitle(String title) => _validateText(title, titleMaxLength);

TextError? validateBody(String body) => _validateText(body, bodyMaxLength);

TextError? _validateText(String text, int max) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return TextError.empty;
  if (trimmed.length > max) return TextError.tooLong;
  return null;
}

/// Empty is fine: the image is optional.
ImageUrlError? validateImageUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty) return null;
  if (url.length > imageUrlMaxLength) return ImageUrlError.tooLong;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return ImageUrlError.notHttps;
  }
  return null;
}

SendAtError? validateSendAt(DateTime? sendAt, DateTime now) {
  if (sendAt == null) return SendAtError.missing;
  if (sendAt.isBefore(now.add(scheduleMinLead))) return SendAtError.tooSoon;
  if (sendAt.isAfter(now.add(scheduleMaxLead))) return SendAtError.tooFar;
  return null;
}

final RegExp _deviceToken = RegExp(r'^[A-Za-z0-9_:\-]{20,4096}$');

/// A Firebase registration token, as the API accepts it.
bool isValidDeviceToken(String raw) => _deviceToken.hasMatch(raw.trim());
