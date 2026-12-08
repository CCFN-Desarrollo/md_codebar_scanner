/// Sucursal devuelta por `GET /api/Warehouse/list` (SAP_API).
class Warehouse {
  final String whsCode;
  final String whsName;

  /// Tipo de almacen (OWHS.U_TIPOALM): ME = menudeo, MA, CE.
  final String tipoAlm;

  /// Serie de orden de venta de la sucursal (NNM1.Series).
  final String series;

  const Warehouse({
    required this.whsCode,
    required this.whsName,
    this.tipoAlm = '',
    this.series = '',
  });

  factory Warehouse.fromJson(Map<String, dynamic> json) {
    String text(String key) => (json[key] ?? '').toString().trim();
    return Warehouse(
      whsCode: text('WhsCode').toUpperCase(),
      whsName: text('WhsName'),
      tipoAlm: text('U_TIPOALM').toUpperCase(),
      series: text('Series'),
    );
  }

  Map<String, dynamic> toJson() => {
    'WhsCode': whsCode,
    'WhsName': whsName,
    'U_TIPOALM': tipoAlm,
    'Series': series,
  };

  /// Menudeo si es ME o si no tiene tipo capturado.
  bool get esMenudeo => tipoAlm.isEmpty || tipoAlm == 'ME';

  /// Sucursales que no son de menudeo eligen Mayoreo / Medio Mayoreo.
  bool get permiteListaPrecios => !esMenudeo;

  /// "S16 - Nombre", o solo el codigo si no hay nombre.
  String get label => whsName.isEmpty ? whsCode : '$whsCode - $whsName';

  /// Acepta la lista del API; si el API manda un solo objeto, lo envuelve.
  static List<Warehouse> listFromJson(dynamic json) {
    final items = json is List ? json : (json is Map ? [json] : const []);
    return items
        .whereType<Map>()
        .map((e) => Warehouse.fromJson(Map<String, dynamic>.from(e)))
        .where((w) => w.whsCode.isNotEmpty)
        .toList()
      ..sort(compareByCode);
  }

  static final _codeParts = RegExp(r'^(\D*)(\d*)(.*)$');

  /// Orden por codigo con el numero como numero: S2 < S10, S09 < S10.
  static int compareByCode(Warehouse a, Warehouse b) {
    final ma = _codeParts.firstMatch(a.whsCode)!;
    final mb = _codeParts.firstMatch(b.whsCode)!;
    var c = ma.group(1)!.compareTo(mb.group(1)!);
    if (c != 0) return c;
    final na = int.tryParse(ma.group(2)!) ?? -1;
    final nb = int.tryParse(mb.group(2)!) ?? -1;
    c = na.compareTo(nb);
    if (c != 0) return c;
    return a.whsCode.compareTo(b.whsCode);
  }

  static Warehouse? find(List<Warehouse> list, String code) {
    final target = code.trim().toUpperCase();
    for (final w in list) {
      if (w.whsCode == target) return w;
    }
    return null;
  }
}
