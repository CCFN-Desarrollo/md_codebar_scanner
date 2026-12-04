import 'package:flutter/material.dart';

import '../models/price_list_type.dart';
import '../utils/colors.dart';

/// Radio "Lista de Precios: Mayoreo | Medio Mayoreo".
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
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
              Icon(Icons.sell_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Lista de Precios',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          // Material propio: los RadioListTile pintan el efecto de toque en el
          // Material mas cercano y el fondo blanco del Container lo taparia.
          Material(
            type: MaterialType.transparency,
            child: RadioGroup<PriceListType>(
              groupValue: value,
              onChanged: (t) {
                if (enabled && t != null) onChanged(t);
              },
              child: Row(
                children: [
                  for (final t in PriceListType.seleccionables)
                    Expanded(
                      child: RadioListTile<PriceListType>(
                        key: ValueKey('price-list-${t.value}'),
                        value: t,
                        enabled: enabled,
                        title: Text(
                          t.label,
                          style: const TextStyle(fontSize: 14),
                        ),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
