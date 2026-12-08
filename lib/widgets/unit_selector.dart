import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../utils/colors.dart';

/// Unidad de medida a imprimir (PZ, CAJA24...) con su precio con IVA.
/// Solo se muestra cuando `product.canChooseUnit` (Mayoreo / Medio Mayoreo
/// con mas de una unidad); lo decide quien lo usa.
class UnitSelector extends StatelessWidget {
  final Product product;
  final ValueChanged<UnitOfMeasure> onChanged;

  /// Version de un renglon para la impresion en lote.
  final bool compact;
  final bool enabled;

  const UnitSelector({
    super.key,
    required this.product,
    required this.onChanged,
    this.compact = false,
    this.enabled = true,
  });

  static String optionLabel(UnitOfMeasure unit) =>
      '${unit.baseCode} · \$${unit.priceWithTax.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final units = product.pricedUnits;
    final selected = units
        .where((u) => u.sameAs(product.selectedUnit))
        .firstOrNull;

    if (compact) {
      return DropdownButton<UnitOfMeasure>(
        value: selected,
        isDense: true,
        underline: const SizedBox.shrink(),
        icon: Icon(Icons.arrow_drop_down, color: AppColors.primary),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        items: [
          for (final u in units)
            DropdownMenuItem(value: u, child: Text(optionLabel(u))),
        ],
        onChanged: enabled
            ? (u) {
                if (u != null) onChanged(u);
              }
            : null,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.straighten, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Unidad de Medida',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in units)
                ChoiceChip(
                  label: Text(optionLabel(u)),
                  selected: u.sameAs(selected),
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  onSelected: enabled ? (_) => onChanged(u) : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
