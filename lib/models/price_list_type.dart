import 'warehouse_model.dart';

/// Lista de precios con la que trabaja el equipo.
/// Se guarda en SharedPreferences y la usara la consulta de precios.
enum PriceListType {
  menudeo('menudeo', 'Menudeo'),
  mayoreo('mayoreo', 'Mayoreo'),
  medioMayoreo('medio_mayoreo', 'Medio Mayoreo');

  final String value;
  final String label;

  const PriceListType(this.value, this.label);

  /// Opciones del selector en sucursales que no son de menudeo.
  static const List<PriceListType> seleccionables = [mayoreo, medioMayoreo];

  static PriceListType? fromValue(String? value) {
    for (final t in values) {
      if (t.value == value) return t;
    }
    return null;
  }

  /// Lista efectiva para una sucursal:
  /// - menudeo (o sucursal desconocida) -> menudeo;
  /// - si no, la guardada si es Mayoreo / Medio Mayoreo; por defecto Mayoreo.
  static PriceListType resolve(Warehouse? warehouse, PriceListType? saved) {
    if (warehouse == null || warehouse.esMenudeo) return menudeo;
    return seleccionables.contains(saved) ? saved! : mayoreo;
  }
}
