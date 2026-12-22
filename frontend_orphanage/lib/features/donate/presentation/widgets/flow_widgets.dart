import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../state/donation_flow_state.dart';

/// "1 Montant — 2 Paiement — 3 Confirmation — 4 Merci".
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.step, this.showLabels = true});

  final DonateStep step;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    const labels = DonateStep.indicatorLabels;
    final current = step.indicatorIndex;

    return Semantics(
      label: AppStrings.stepProgress(
        current + 1,
        labels.length,
        labels[current],
      ),
      excludeSemantics: true,
      // Each step gets at most 84 px, less on narrow cards, so the row
      // always fits (the connecting lines take what is left).
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dotWidth = (constraints.maxWidth / labels.length).clamp(
            48.0,
            84.0,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                _Dot(
                  width: dotWidth,
                  number: i + 1,
                  label: showLabels ? labels[i] : null,
                  isDone: i < current,
                  isCurrent: i == current,
                ),
                if (i < labels.length - 1)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 15),
                      child: Container(
                        height: 2,
                        color: i < current
                            ? AppColors.brown
                            : AppColors.divider,
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.width,
    required this.number,
    required this.label,
    required this.isDone,
    required this.isCurrent,
  });

  final double width;
  final int number;
  final String? label;
  final bool isDone;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final filled = isDone || isCurrent;
    return SizedBox(
      width: width,
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? AppColors.brown : AppColors.white,
              border: Border.all(
                color: filled ? AppColors.brown : AppColors.sand,
                width: 2,
              ),
            ),
            child: isDone
                ? const Icon(Icons.check, size: 18, color: AppColors.white)
                : Text(
                    '$number',
                    style: AppTextStyles.navItem.copyWith(
                      color: filled ? AppColors.white : AppColors.brown,
                    ),
                  ),
          ),
          if (label != null) ...[
            const SizedBox(height: 6),
            Text(
              label!.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                color: isCurrent ? AppColors.brown : AppColors.brownMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Step title, bold and uppercase like the rest of the site.
class FlowTitle extends StatelessWidget {
  const FlowTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        textAlign: TextAlign.center,
        style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
      ),
    );
  }
}

/// Red message box for errors that concern the whole step.
class FlowErrorBanner extends StatelessWidget {
  const FlowErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A selectable tile (amount preset, payment method).
class SelectableTile extends StatelessWidget {
  const SelectableTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.brown : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(
            color: selected ? AppColors.brown : AppColors.divider,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: AppTextStyles.navItem.copyWith(
                color: selected ? AppColors.white : AppColors.brown,
              ),
              child: IconTheme.merge(
                data: IconThemeData(
                  color: selected ? AppColors.white : AppColors.brown,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two buttons side by side (back + main action), stacked on narrow cards.
class FlowActions extends StatelessWidget {
  const FlowActions({super.key, required this.primary, this.secondary});

  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final secondary = this.secondary;
    if (secondary == null) {
      return SizedBox(width: double.infinity, child: primary);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 380) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [primary, const SizedBox(height: 12), secondary],
          );
        }
        return Row(
          children: [
            Expanded(child: secondary),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: primary),
          ],
        );
      },
    );
  }
}
