import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

/// The direction of free text someone wrote (a notification title, a content
/// title), from its own words: English reads left to right in the Arabic UI
/// and Arabic right to left in the English one. Null when the text has no
/// letters to tell by, so the widget falls back to the UI's direction.
TextDirection? textDirectionOf(String text) {
  if (!intl.Bidi.hasAnyRtl(text) && !intl.Bidi.hasAnyLtr(text)) return null;
  return intl.Bidi.detectRtlDirectionality(text)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
