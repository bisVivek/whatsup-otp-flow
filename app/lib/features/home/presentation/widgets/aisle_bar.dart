import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/grocery.dart';
import 'produce_art.dart';

/// The aisles as a row of chips; the chosen one fills green.
class AisleBar extends StatelessWidget {
  const AisleBar({super.key, required this.selected, required this.onSelected});

  final Aisle selected;
  final ValueChanged<Aisle> onSelected;

  static const _icons = {
    Aisle.fruits: Produce.mango,
    Aisle.vegetables: Produce.carrot,
    Aisle.dairy: Produce.milk,
    Aisle.bakery: Produce.bread,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
        itemCount: Aisle.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final aisle = Aisle.values[i];
          final on = aisle == selected;
          final icon = _icons[aisle];
          return Semantics(
            container: true,
            button: true,
            selected: on,
            label: aisle.label,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelected(aisle),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: AppMotion.curve,
                padding: EdgeInsets.fromLTRB(icon == null ? 18 : 6, 0, 16, 0),
                decoration: BoxDecoration(
                  color: on
                      ? context.c(AppColors.accent)
                      : context.c(AppColors.card),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: on
                        ? context.c(AppColors.accent)
                        : context.c(AppColors.hairline),
                  ),
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        width: 34,
                        height: 34,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on
                              ? BrandColors.white
                              : context.c(AppColors.tint),
                        ),
                        child: ProduceArt(icon, shadow: false),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      aisle.label,
                      style: AppText.label.copyWith(
                        color: on
                            ? context.c(AppColors.onAccent)
                            : context.c(AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
