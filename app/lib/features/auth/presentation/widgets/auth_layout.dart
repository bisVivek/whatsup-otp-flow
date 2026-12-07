import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/brand_mark.dart';

/// Shared frame for the sign in steps after the first: a top bar with back
/// and the wordmark, then title, subtitle, form and footer. The footer sits
/// at the bottom and steps aside while the keyboard is up.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });

  final String title;
  final Widget subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    final canPop = Navigator.of(context).canPop();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 52,
            child: Row(
              children: [
                if (canPop)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x3,
                    ),
                    minimumSize: const Size(48, 48),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Semantics(
                      label: 'Back',
                      child: Icon(
                        CupertinoIcons.chevron_left,
                        size: 24,
                        color: context.c(AppColors.textPrimary),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: AppSpace.auth),
                const BrandMark(size: 20),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: AuthColumn(
                padding: const EdgeInsets.only(top: AppSpace.x4),
                children: [
                  Text(
                    title,
                    style: AppText.largeTitle.copyWith(
                      color: context.c(AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(height: AppSpace.x2),
                  DefaultTextStyle(
                    style: AppText.callout.copyWith(
                      color: context.c(AppColors.textSecondary),
                    ),
                    child: subtitle,
                  ),
                  const SizedBox(height: AppSpace.x8),
                  child,
                  const SizedBox(height: AppSpace.x6),
                ],
              ),
            ),
          ),
          if (footer != null && !keyboardUp)
            AuthColumn(
              padding: const EdgeInsets.only(bottom: AppSpace.x4),
              children: [
                DefaultTextStyle(
                  style: AppText.footnote.copyWith(
                    color: context.c(AppColors.textMuted),
                  ),
                  textAlign: TextAlign.center,
                  child: footer!,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Centred column with the sign in screens' side margins, no wider than a
/// phone form on tablets.
class AuthColumn extends StatelessWidget {
  const AuthColumn({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Padding(
          padding: padding.add(
            const EdgeInsets.symmetric(horizontal: AppSpace.auth),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
