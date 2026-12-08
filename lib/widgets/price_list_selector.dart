import 'package:flutter/material.dart';

import '../models/price_list_type.dart';
import '../utils/colors.dart';

/// "Tipo de Almacén: Mayoreo | Medio Mayoreo", con el mismo control que el
/// tipo de impresora (Bluetooth | Servicio) en Configuracion.
/// Solo se muestra en sucursales que no son de menudeo (lo decide quien lo usa).
class PriceListSelector extends StatelessWidget {
  final PriceListType value;
  final ValueChanged<PriceListType> onChanged;
  final bool enabled;

  const PriceListSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  static const _icons = {
    PriceListType.mayoreo: Icons.inventory_2_outlined,
    PriceListType.medioMayoreo: Icons.shopping_basket_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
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
              Icon(Icons.warehouse_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Tipo de Almacén',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<PriceListType>(
              segments: [
                for (final t in PriceListType.seleccionables)
                  ButtonSegment(
                    value: t,
                    label: Text(t.label),
                    icon: Icon(_icons[t]),
                  ),
              ],
              selected: {value},
              onSelectionChanged: enabled
                  ? (selection) => onChanged(selection.first)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
