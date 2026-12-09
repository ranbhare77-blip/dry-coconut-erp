import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import 'common.dart';

/// Column definition for a responsive report table.
final class ReportColumn {
  const ReportColumn(this.label, {this.flex = 2, this.numeric = false});

  final String label;
  final double flex;
  final bool numeric;
}

/// A horizontally scrollable table that keeps numbers aligned on Android.
class ReportTable extends StatelessWidget {
  const ReportTable({
    super.key,
    required this.columns,
    required this.rows,
    this.minWidth = 680,
    this.emptyMessage,
  });

  final List<ReportColumn> columns;
  final List<List<Widget>> rows;
  final double minWidth;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(
          child: Text(
            emptyMessage ??
                l10n.t(
                  'Nothing to show for this selection.',
                  'या निवडीसाठी काही नाही.',
                ),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? (constraints.maxWidth < minWidth
                  ? minWidth
                  : constraints.maxWidth)
            : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Table(
              columnWidths: <int, TableColumnWidth>{
                for (var index = 0; index < columns.length; index++)
                  index: FlexColumnWidth(columns[index].flex.toDouble()),
              },
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.6,
                ),
                top: BorderSide(color: theme.colorScheme.outlineVariant),
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              children: <TableRow>[
                TableRow(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                  ),
                  children: <Widget>[
                    for (final column in columns)
                      _Cell(
                        numeric: column.numeric,
                        child: Text(
                          column.label.toUpperCase(),
                          style: AppTypography.style(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: theme.colorScheme.onSurfaceVariant,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                  ],
                ),
                for (final row in rows)
                  TableRow(
                    children: <Widget>[
                      for (
                        var index = 0;
                        index < columns.length && index < row.length;
                        index++
                      )
                        _Cell(
                          numeric: columns[index].numeric,
                          child: row[index],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.child, required this.numeric});

  final Widget child;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Align(
        alignment: numeric ? Alignment.centerRight : Alignment.centerLeft,
        child: DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
          textAlign: numeric ? TextAlign.right : TextAlign.left,
          child: child,
        ),
      ),
    );
  }
}

/// Two date fields used by every report page.
class DateRangeSelector extends StatelessWidget {
  const DateRangeSelector({
    super.key,
    required this.from,
    required this.to,
    required this.onFromChanged,
    required this.onToChanged,
    this.trailing,
  });

  final DateTime from;
  final DateTime to;
  final ValueChanged<DateTime> onFromChanged;
  final ValueChanged<DateTime> onToChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fields = <Widget>[
            DateField(
              label: l10n.t('From', 'पासून'),
              value: from,
              onChanged: (value) {
                onFromChanged(value);
                if (value.isAfter(to)) {
                  onToChanged(value);
                }
              },
            ),
            DateField(
              label: l10n.t('To', 'पर्यंत'),
              value: to,
              onChanged: onToChanged,
            ),
          ];
          if (constraints.maxWidth >= 760) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                for (var index = 0; index < fields.length; index++) ...<Widget>[
                  SizedBox(width: 190, child: fields[index]),
                  const SizedBox(width: AppSpacing.md),
                ],
                if (trailing != null) ...<Widget>[const Spacer(), trailing!],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final field in fields) ...<Widget>[
                field,
                const SizedBox(height: AppSpacing.md),
              ],
              if (trailing != null) trailing!,
            ],
          );
        },
      ),
    );
  }
}
