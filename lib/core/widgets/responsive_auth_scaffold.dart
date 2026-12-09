import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../constants/breakpoints.dart';
import '../theme/app_colors.dart';
import 'language_toggle.dart';

/// Shared responsive shell for all auth screens.
///
/// - Wide (≥ [Breakpoints.desktop]): a two-pane layout — branded panel on the
///   leading side, the [form] card on the trailing side.
/// - Narrow: a single centered, scrollable card with a compact brand header.
///
/// A [LanguageToggle] is pinned to the top-trailing corner on every size.
class ResponsiveAuthScaffold extends StatelessWidget {
  const ResponsiveAuthScaffold({super.key, required this.form});

  /// The screen-specific form content (header + fields + actions).
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= Breakpoints.desktop;
                return isWide
                    ? _WideLayout(form: form)
                    : _NarrowLayout(form: form);
              },
            ),
            const PositionedDirectional(
              top: 20,
              end: 20,
              child: LanguageToggle(),
            ),
          ],
        ),
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.form});
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(flex: 5, child: _BrandPanel()),
        Expanded(
          flex: 4,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(40),
              child: _FormCard(form: form),
            ),
          ),
        ),
      ],
    );
  }
}

class _NarrowLayout extends StatelessWidget {
  const _NarrowLayout({required this.form});
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 64, 20, 24),
        child: Column(
          children: [
            const _CompactBrandHeader(),
            const SizedBox(height: 28),
            _FormCard(form: form),
          ],
        ),
      ),
    );
  }
}

/// White card wrapper that constrains the form width on large screens.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.form});
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.04),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: form,
      ),
    );
  }
}

/// The decorative branded panel shown on wide screens.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(56),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _BrandMark(onDark: true, large: true),
            const SizedBox(height: 32),
            Text(
              l10n.welcomeBack,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.signInSubtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The compact logo + name shown above the form on narrow screens.
class _CompactBrandHeader extends StatelessWidget {
  const _CompactBrandHeader();

  @override
  Widget build(BuildContext context) {
    return const _BrandMark(onDark: false, large: false);
  }
}

/// The square "K" logo tile plus the brand wordmark.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.onDark, required this.large});
  final bool onDark;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tile = large ? 56.0 : 44.0;
    final nameColor = onDark ? Colors.white : AppColors.textPrimary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: tile,
          height: tile,
          decoration: BoxDecoration(
            color: onDark ? Colors.white : AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            'K',
            style: TextStyle(
              color: onDark ? AppColors.primary : Colors.white,
              fontSize: large ? 28 : 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.brandName,
              style: TextStyle(
                color: nameColor,
                fontSize: large ? 26 : 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              l10n.brandTagline,
              style: TextStyle(
                color: onDark
                    ? Colors.white.withValues(alpha: 0.8)
                    : AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
