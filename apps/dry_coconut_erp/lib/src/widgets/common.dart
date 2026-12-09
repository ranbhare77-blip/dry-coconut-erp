import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../localization/app_localizations.dart';
import '../localization/formatters.dart';
import '../localization/labels.dart';

/// Renders an async value with honest loading, error and empty states.
class AsyncPanel<T> extends StatelessWidget {
  const AsyncPanel({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
    this.loadingLabel,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return value.when(
      data: builder,
      loading: () => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                loadingLabel ?? l10n.t('Loading…', 'लोड होत आहे…'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      error: (error, stackTrace) =>
          _FailurePanel(error: error, onRetry: onRetry),
    );
  }
}

class _FailurePanel extends StatelessWidget {
  const _FailurePanel({required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                size: 34,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.t('Something went wrong', 'काहीतरी चूक झाली'),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _message(error),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.commonRetry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _message(Object error) {
    if (error is AppFailure) {
      return error.message;
    }
    return error.toString();
  }
}

IconData documentIcon(DocumentType type) => switch (type) {
  DocumentType.purchase => Icons.shopping_cart_outlined,
  DocumentType.sale => Icons.receipt_long_outlined,
  DocumentType.purchaseReturn => Icons.assignment_return_outlined,
  DocumentType.saleReturn => Icons.keyboard_return_rounded,
};

AppBadgeTone documentTone(DocumentStatus status) => switch (status) {
  DocumentStatus.draft => AppBadgeTone.neutral,
  DocumentStatus.pendingApproval => AppBadgeTone.warning,
  DocumentStatus.approved => AppBadgeTone.success,
  DocumentStatus.rejected => AppBadgeTone.danger,
  DocumentStatus.cancelled => AppBadgeTone.danger,
};

AppBadgeTone voucherTone(VoucherStatus status) => switch (status) {
  VoucherStatus.draft => AppBadgeTone.neutral,
  VoucherStatus.pendingApproval => AppBadgeTone.warning,
  VoucherStatus.approved => AppBadgeTone.success,
  VoucherStatus.rejected => AppBadgeTone.danger,
  VoucherStatus.cancelled => AppBadgeTone.danger,
};

/// Text wrapping a rupee amount with tabular figures.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.paise, {
    super.key,
    this.size,
    this.weight = FontWeight.w700,
    this.color,
    this.align,
  });

  final int paise;
  final double? size;
  final FontWeight weight;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatMoney(paise),
      textAlign: align,
      style: AppTypography.style(
        size: size ?? 14,
        weight: weight,
        color: color ?? Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

/// Small muted caption followed by a stronger value.
class LabeledValue extends StatelessWidget {
  const LabeledValue({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled search box used above lists.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: AppLocalizations.of(context).commonClose,
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
      ),
    );
  }
}

/// Date form field with a calendar picker and manual entry through the picker.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadii.control,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate ?? DateTime(2000),
          lastDate: lastDate ?? DateTime(2100),
        );
        if (picked != null) {
          onChanged(picked);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(formatDate(value)),
      ),
    );
  }
}

/// Async value helper for imperative button actions.
Future<void> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    if (!context.mounted) {
      return;
    }
    if (success != null && messenger != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
  } on AppFailure catch (failure) {
    if (!context.mounted) {
      return;
    }
    if (messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  } on Object catch (error) {
    if (!context.mounted) {
      return;
    }
    if (messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.t('Could not complete: $error', 'पूर्ण होऊ शकले नाही: $error'),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel ?? l10n.t('Confirm', 'पुष्टी करा')),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<String?> promptTextDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? initialValue,
  int maxLines = 3,
  String? confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: initialValue ?? '');
  try {
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) {
                Navigator.of(context).pop(value);
              }
            },
            child: Text(confirmLabel ?? l10n.t('Save', 'जतन करा')),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

/// Responsive tab scaffold that keeps Android usable.
class PageTabs extends StatelessWidget {
  const PageTabs({
    super.key,
    required this.tabs,
    required this.children,
    this.initialIndex = 0,
  });

  final List<String> tabs;
  final List<Widget> children;
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex,
      child: Column(
        children: <Widget>[
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: <Widget>[for (final tab in tabs) Tab(text: tab)],
            ),
          ),
          Expanded(child: TabBarView(children: children)),
        ],
      ),
    );
  }
}
