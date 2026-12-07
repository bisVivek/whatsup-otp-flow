import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../ui/app_button.dart';
import '../../../ui/app_text_field.dart';
import '../../../ui/brand_mark.dart';
import '../../../ui/inline_message.dart';
import '../../../ui/reveal.dart';
import '../../../ui/slow_hint.dart';
import '../../../ui/wave_header.dart';
import '../application/otp_flow_controller.dart';
import 'widgets/auth_layout.dart';
import 'widgets/rider_intro.dart';

/// Sign in: a green wave header with the wordmark, then the WhatsApp number
/// form, a delivery rider, and the invite-only note pinned to the bottom.
///
/// Entrance: the green panel rises from full screen into the wave header
/// (picking up from the green splash), the form flows in behind it, bottom
/// block first, and the rider scoots in from the right once.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin, EntranceAnimation {
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(
      text: ref.read(otpFlowControllerProvider).displayPhone,
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final sent = await ref
        .read(otpFlowControllerProvider.notifier)
        .requestCode(_phone.text);
    if (sent && mounted) context.push(Routes.verify);
  }

  /// Wraps a block in its slot of the entrance. Slots count up from the
  /// bottom of the screen, because the rising edge uncovers it first.
  Widget _flow(int slotFromBottom, Widget child) {
    final begin = 0.12 + slotFromBottom * 0.04;
    return Reveal(
      animation: entrance,
      begin: begin,
      end: begin + 0.3,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(otpFlowControllerProvider);
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;

    return CupertinoPageScaffold(
      // Header and form scroll together; the note sits at the bottom of the
      // screen, or below the form when the keyboard leaves no room.
      child: LayoutBuilder(
        builder: (context, viewport) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    AuthColumn(
                      padding: const EdgeInsets.only(top: AppSpace.x2),
                      children: [
                        _flow(
                          5,
                          Text(
                            'Sign in',
                            style: AppText.largeTitle.copyWith(
                              color: context.c(AppColors.textPrimary),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.x2),
                        _flow(
                          4,
                          Text(
                            "Enter your WhatsApp number and we'll send you a 6-digit code on WhatsApp",
                            style: AppText.callout.copyWith(
                              color: context.c(AppColors.textSecondary),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.x6),
                        _flow(
                          3,
                          AutofillGroup(
                            child: AppTextField(
                              controller: _phone,
                              label: 'WhatsApp number',
                              placeholder: 'Enter your WhatsApp number',
                              icon: CupertinoIcons.phone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.go,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9+()\s-]'),
                                ),
                                LengthLimitingTextInputFormatter(20),
                              ],
                              hasError: flow.error != null,
                              enabled: !flow.busy,
                              onChanged: (_) => ref
                                  .read(otpFlowControllerProvider.notifier)
                                  .clearError(),
                              onSubmitted: (_) => _submit(),
                            ),
                          ),
                        ),
                        InlineMessage(message: flow.error),
                        const SizedBox(height: AppSpace.x5),
                        _flow(
                          2,
                          AppButton(
                            label: 'Send code',
                            loading: flow.busy,
                            onPressed: _submit,
                          ),
                        ),
                        SlowHint(waiting: flow.busy),
                        if (!keyboardUp) ...[
                          const SizedBox(height: AppSpace.x6),
                          RiderIntro(
                            entrance: entrance,
                            size: (viewport.maxWidth * 0.66).clamp(
                              180.0,
                              280.0,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                if (!keyboardUp)
                  SafeArea(
                    top: false,
                    child: AuthColumn(
                      padding: const EdgeInsets.only(
                        top: AppSpace.x8,
                        bottom: AppSpace.x4,
                      ),
                      children: [
                        _flow(
                          0,
                          Text(
                            "Invite only. If nobody invited you, the app isn't ready for you either",
                            textAlign: TextAlign.center,
                            style: AppText.footnote.copyWith(
                              color: context.c(AppColors.textMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return WaveHeader(
      reveal: entrance,
      padding: const EdgeInsets.fromLTRB(AppSpace.auth, 68, AppSpace.auth, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(size: 34, onDark: true),
          const SizedBox(height: AppSpace.x3),
          Text(
            'Welcome! Sign in to continue.',
            style: AppText.body.copyWith(
              color: BrandColors.white.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}
