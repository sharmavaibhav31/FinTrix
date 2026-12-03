import 'package:flutter/material.dart';
import '../domain/money.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Hairline-bordered surface card (SRS Section 7: 20dp radius, 4/8 grid).
class FintrixCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const FintrixCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final card = Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: tokens.hairline),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );

    if (semanticLabel == null) return card;
    return Semantics(label: semanticLabel, child: card);
  }
}

/// Displays a [Money] value with tabular figures, optional masking, and
/// explicit sign prefix so colour is never the sole signal (NFR-10).
class FintrixAmountText extends StatelessWidget {
  final Money amount;
  final TextStyle? style;
  final bool hideAmounts;
  final bool showPaise;
  final bool colorCodeNegative;

  const FintrixAmountText({
    super.key,
    required this.amount,
    this.style,
    this.hideAmounts = false,
    this.showPaise = false,
    this.colorCodeNegative = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final base = style ?? Theme.of(context).textTheme.titleMedium!;
    final color = (colorCodeNegative && amount.isNegative && !hideAmounts)
        ? tokens.negative
        : (base.color ?? tokens.text);

    final display = hideAmounts
        ? '₹••••'
        : amount.formatIndian(showPaise: showPaise);

    return Text(
      display,
      style: base.copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Full-pill chip with minimum 48dp touch target when interactive (NFR-09).
class FintrixChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  const FintrixChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = selected ? tokens.accent : tokens.surface;
    final fg = selected ? tokens.onAccent : tokens.text;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      child: Material(
        color: bg,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? tokens.accent : tokens.hairline),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Text(
                  label,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Merchant or bank monogram tile (SRS Section 7: no third-party logos).
class MonogramTile extends StatelessWidget {
  final String name;
  final double size;

  const MonogramTile({
    super.key,
    required this.name,
    this.size = 40,
  });

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.background,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: tokens.hairline),
      ),
      child: Text(
        _initials,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: tokens.accent,
            ),
      ),
    );
  }
}

/// Consistent empty/error/permission state card (SRS Section 7).
class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return FintrixCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: tokens.mutedText),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

