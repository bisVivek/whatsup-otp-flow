import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/grouped_section.dart';
import '../../../ui/reveal.dart';
import '../../../ui/tab_entrance.dart';
import '../../auth/application/auth_controller.dart';
import '../../queries/presentation/sent_queries_screen.dart';
import '../../queries/presentation/stores_screen.dart';
import '../application/cart_controller.dart';
import '../domain/grocery.dart';
import 'widgets/produce_art.dart';
import 'widgets/shop_tab_bar.dart';

/// The profile tab: who's signed in, what's in their basket, and sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    required this.active,
    required this.onOpenBasket,
  });

  final bool active;
  final VoidCallback onOpenBasket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final lines = ref.watch(cartProvider);
    final top = MediaQuery.paddingOf(context).top;

    return TabEntrance(
      active: active,
      builder: (context, enter) => ListView(
        padding: EdgeInsets.only(bottom: ShopTabBar.clearance(context) + 24),
        children: [
          _Header(
            animation: enter,
            top: top,
            initials: user?.initials ?? '',
            name: user?.name ?? '',
            contact: user?.contact ?? '',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpace.x6),
                Reveal(
                  animation: enter,
                  begin: 0.2,
                  end: 0.75,
                  child: GroupedSection(
                    header: 'ACCOUNT',
                    children: [
                      GroupedRow(
                        icon: CupertinoIcons.person,
                        title: 'Name',
                        value: user?.name,
                      ),
                      GroupedRow(
                        icon: CupertinoIcons.chat_bubble_text,
                        title: 'WhatsApp',
                        value: user?.phone == null ? '—' : user!.contact,
                      ),
                      GroupedRow(
                        icon: CupertinoIcons.mail,
                        title: 'Email',
                        value: user?.email,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x6),
                Reveal(
                  animation: enter,
                  begin: 0.3,
                  end: 0.85,
                  child: GroupedSection(
                    header: 'SHOPPING',
                    footer: 'Delivered in about 12 minutes, 7 am to 11 pm.',
                    children: [
                      GroupedRow(
                        icon: CupertinoIcons.bag,
                        title: 'Basket',
                        value: lines.isEmpty
                            ? 'Empty'
                            : '${lines.count} · ${rupees(lines.total)}',
                        showChevron: true,
                        onTap: onOpenBasket,
                      ),
                      GroupedRow(
                        icon: CupertinoIcons.building_2_fill,
                        title: 'Stores',
                        showChevron: true,
                        onTap: () => StoresScreen.open(context),
                      ),
                      GroupedRow(
                        icon: CupertinoIcons.chat_bubble_2,
                        title: 'WhatsApp queries',
                        showChevron: true,
                        onTap: () =>
                            Navigator.of(context, rootNavigator: true).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => const SentQueriesScreen(),
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x6),
                Reveal(
                  animation: enter,
                  begin: 0.4,
                  end: 0.95,
                  child: GroupedSection(
                    children: [
                      GroupedRow(
                        icon: CupertinoIcons.square_arrow_right,
                        title: 'Sign out',
                        destructive: true,
                        onTap: () => confirmSignOut(context, ref),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Green band with the avatar popping in over a couple of drifting bits of
/// produce, then the name and number.
class _Header extends StatelessWidget {
  const _Header({
    required this.animation,
    required this.top,
    required this.initials,
    required this.name,
    required this.contact,
  });

  final Animation<double> animation;
  final double top;
  final String initials;
  final String name;
  final String contact;

  static const _cream = Color(0xFFF6F1E4);

  @override
  Widget build(BuildContext context) {
    final pop = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
    );
    // Light status bar icons over the dark band.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpace.page,
          top + AppSpace.x8,
          AppSpace.page,
          AppSpace.x8,
        ),
        decoration: const BoxDecoration(
          color: BrandColors.deepest,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Produce that slides in from the edge, behind everything.
            for (final (p, right, y, size, from) in const [
              (Produce.lemon, -6.0, -10.0, 70.0, 0.15),
              (Produce.strawberry, 64.0, 70.0, 46.0, 0.25),
            ])
              Positioned(
                right: right,
                top: y,
                width: size,
                height: size,
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) {
                    final t = Interval(
                      from,
                      from + 0.6,
                      curve: AppMotion.curve,
                    ).transform(animation.value);
                    return Opacity(
                      opacity: t * 0.9,
                      child: Transform.translate(
                        offset: Offset(60 * (1 - t), 0),
                        child: Transform.rotate(
                          angle: -0.5 * (1 - t),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: ProduceArt(p),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScaleTransition(
                  scale: pop,
                  child: Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: BrandColors.mint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: BrandColors.green,
                        width: 3,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      ),
                    ),
                    child: Text(
                      initials,
                      style: AppText.title.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: BrandColors.deepest,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                Reveal(
                  animation: animation,
                  begin: 0.1,
                  end: 0.65,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          name,
                          style: AppText.largeTitle.copyWith(
                            fontSize: 30,
                            letterSpacing: -0.6,
                            color: _cream,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        contact,
                        style: AppText.callout.copyWith(
                          color: _cream.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks first, from the bottom; signing out ends the session on the server
/// and takes the app back to sign in.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final user = ref.read(authControllerProvider).value;
  final confirmed = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      title: user == null ? null : Text(user.name),
      message: const Text('Your basket empties when you sign out.'),
      actions: [
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Sign out'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
    ),
  );
  if (confirmed == true) {
    await ref.read(authControllerProvider.notifier).signOut();
  }
}
