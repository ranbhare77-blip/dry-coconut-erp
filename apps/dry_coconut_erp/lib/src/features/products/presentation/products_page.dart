import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';
import 'product_editor_dialog.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openEditor({Product? product}) async {
    final result = await showProductEditor(context, product: product);
    if (result == null || !mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .saveProduct(product: result, actor: actor),
      success: AppLocalizations.of(
        context,
      ).t('Product saved.', 'उत्पादन जतन झाले.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider(true));
    final canManage = ref.watch(canProvider(AppPermission.manageMasters));

    return AsyncPanel<List<Product>>(
      value: products,
      onRetry: () => ref.invalidate(productsProvider(true)),
      builder: (rows) {
        final filtered = rows
            .where((product) {
              if (_query.isEmpty) {
                return true;
              }
              final needle = _query.toLowerCase();
              return product.name.toLowerCase().contains(needle) ||
                  product.code.toLowerCase().contains(needle) ||
                  product.category.toLowerCase().contains(needle) ||
                  product.hsnCode.contains(needle);
            })
            .toList(growable: false);

        return SingleChildScrollView(
          key: const Key('products-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Masters', 'मास्टर्स'),
                    title: l10n.t('Products', 'उत्पादने'),
                    subtitle: l10n.t(
                      'Dry coconut grades with their own unit, GST rate, default rates and stock alerts. KG, pieces and bags are independent quantities.',
                      'कोरड्या खोबऱ्याचे प्रकार, प्रत्येकाचे स्वतःचे एकक, जीएसटी दर, डीफॉल्ट दर आणि साठा सूचना. किलो, नग आणि गोणी स्वतंत्र परिमाण आहेत.',
                    ),
                    actions: <Widget>[
                      if (canManage)
                        FilledButton.icon(
                          key: const Key('add-product'),
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('New product', 'नवीन उत्पादन')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: SearchField(
                      controller: _search,
                      hint: l10n.t(
                        'Search products by name, code, category or HSN',
                        'नाव, कोड, श्रेणी किंवा एचएसएनने उत्पादने शोधा',
                      ),
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: filtered.isEmpty
                        ? EmptyState(
                            icon: Icons.inventory_2_outlined,
                            title: l10n.t(
                              'No products yet',
                              'अजून उत्पादने नाहीत',
                            ),
                            message: l10n.t(
                              'Add the dry coconut grades you buy and sell.',
                              'तुम्ही खरेदी-विक्री करता ते कोरड्या खोबऱ्याचे प्रकार जोडा.',
                            ),
                            action: canManage
                                ? FilledButton.icon(
                                    onPressed: () => _openEditor(),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.t('Add product', 'उत्पादन जोडा'),
                                    ),
                                  )
                                : null,
                          )
                        : Column(
                            children: <Widget>[
                              for (
                                var index = 0;
                                index < filtered.length;
                                index++
                              )
                                _ProductRow(
                                  product: filtered[index],
                                  onEdit: canManage
                                      ? () => _openEditor(
                                          product: filtered[index],
                                        )
                                      : null,
                                  showDivider: index != filtered.length - 1,
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.onEdit,
    required this.showDivider,
  });

  final Product product;
  final VoidCallback? onEdit;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reorder = switch (product.unit) {
      StockUnit.kg => product.reorderKg,
      StockUnit.pieces => product.reorderPieces,
      StockUnit.bags => product.reorderBags,
    };

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 19,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppBadge(
                          label: l10n.unitLabel(product.unit),
                          tone: AppBadgeTone.orange,
                        ),
                        if (!product.isActive) ...<Widget>[
                          const SizedBox(width: AppSpacing.xs),
                          AppBadge(
                            label: l10n.t('Inactive', 'निष्क्रिय'),
                            tone: AppBadgeTone.neutral,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      <String>[
                        product.code,
                        if (product.category.isNotEmpty) product.category,
                        'GST ${(product.gstRateBasisPoints / 100).toStringAsFixed(2)}%',
                        if (reorder > 0)
                          '${l10n.t('Alert at', 'सूचना')} ${formatQty(reorder)} ${l10n.unitLabel(product.unit)}',
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (product.purchaseRatePaise > 0 || product.saleRatePaise > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      l10n.t('Purchase / Sale', 'खरेदी / विक्री'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${formatMoney(product.purchaseRatePaise)} · ${formatMoney(product.saleRatePaise)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              if (onEdit != null)
                IconButton(
                  tooltip: l10n.t('Edit', 'संपादित करा'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}
