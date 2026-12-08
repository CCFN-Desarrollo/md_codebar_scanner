// Modelo principal del producto (actualizado)
class Product {
  final String itemCode;
  final String itemName;
  final String codeBar;
  final String foreignName;
  final double price;
  final double priceWithTax;
  final String currency;
  final int priceList;
  final double taxRate;
  final List<UnitOfMeasure> availableUOMs;
  final Promotion? promotion;

  /// Unidad elegida para la etiqueta (solo Mayoreo / Medio Mayoreo). Si es
  /// null se imprime la unidad del codigo escaneado, sin texto de unidad.
  final UnitOfMeasure? selectedUnit;

  Product({
    required this.itemCode,
    required this.itemName,
    required this.codeBar,
    required this.foreignName,
    required this.price,
    required this.priceWithTax,
    required this.currency,
    required this.priceList,
    required this.taxRate,
    required this.availableUOMs,
    this.promotion,
    this.selectedUnit,
  });

  // Constructor para crear un Product vacío
  factory Product.empty() {
    return Product(
      itemCode: '',
      itemName: '',
      codeBar: '',
      foreignName: '',
      price: 0.0,
      priceWithTax: 0.0,
      currency: '',
      priceList: 0,
      taxRate: 0.0,
      availableUOMs: [],
      promotion: null,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      itemCode: json['ItemCode']?.toString() ?? '',
      itemName: json['ItemName']?.toString() ?? '',
      codeBar: json['CodeBars']?.toString() ?? '',
      foreignName: json['ForeignName']?.toString() ?? '',
      price: _parseDouble(json['Price']),
      priceWithTax: _parseDouble(json['PriceWithTax']),
      currency: json['Currency']?.toString() ?? '',
      priceList: _parseInt(json['PriceList']),
      taxRate: _parseDouble(json['TaxRate']),
      availableUOMs: _parseUOMs(json['AvailableUOMs']),
      promotion: _parsePromotion(json['Promotion']),
      selectedUnit: json['SelectedUnit'] is Map<String, dynamic>
          ? UnitOfMeasure.fromJson(json['SelectedUnit'])
          : null,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static Promotion? _parsePromotion(dynamic value) {
    if (value == null) return null;
    if (value is! Map<String, dynamic>) return null;

    final map = value;

    final hasValidPromotionCode =
        map['PromotionCode'] != null &&
        map['PromotionCode'].toString().trim().isNotEmpty;
    final hasValidStatus =
        map['Status'] != null && map['Status'].toString().trim().isNotEmpty;
    final hasValidPrice =
        map['Price'] != null && _parseDouble(map['Price']) > 0;

    if (!hasValidPromotionCode && !hasValidStatus && !hasValidPrice) {
      return null;
    }

    try {
      return Promotion.fromJson(map);
    } catch (e) {
      return null;
    }
  }

  static List<UnitOfMeasure> _parseUOMs(dynamic value) {
    if (value == null) return [];
    if (value is! List) return [];

    return value
        .where((item) => item is Map<String, dynamic>)
        .map((item) => UnitOfMeasure.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'ItemCode': itemCode,
      'ItemName': itemName,
      'CodeBars': codeBar,
      'ForeignName': foreignName,
      'Price': price,
      'PriceWithTax': priceWithTax,
      'Currency': currency,
      'PriceList': priceList,
      'TaxRate': taxRate,
      'AvailableUOMs': availableUOMs.map((uom) => uom.toJson()).toList(),
      'Promotion': promotion?.toJson(),
      if (selectedUnit != null) 'SelectedUnit': selectedUnit!.toJson(),
    };
  }

  Product copyWith({
    String? itemCode,
    String? itemName,
    String? codeBar,
    String? foreignName,
    double? price,
    double? priceWithTax,
    String? currency,
    int? priceList,
    double? taxRate,
    List<UnitOfMeasure>? availableUOMs,
    Promotion? promotion,
    UnitOfMeasure? selectedUnit,
  }) {
    return Product(
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      codeBar: codeBar ?? this.codeBar,
      foreignName: foreignName ?? this.foreignName,
      price: price ?? this.price,
      priceWithTax: priceWithTax ?? this.priceWithTax,
      currency: currency ?? this.currency,
      priceList: priceList ?? this.priceList,
      taxRate: taxRate ?? this.taxRate,
      availableUOMs: availableUOMs ?? this.availableUOMs,
      promotion: promotion ?? this.promotion,
      selectedUnit: selectedUnit ?? this.selectedUnit,
    );
  }

  /// Unidades con precio, en el orden de SAP.
  List<UnitOfMeasure> get pricedUnits =>
      availableUOMs.where((u) => u.baseCode.isNotEmpty).toList();

  /// Se puede elegir unidad solo en Mayoreo / Medio Mayoreo y si hay mas de
  /// una unidad.
  bool get canChooseUnit => selectedUnit != null && pricedUnits.length > 1;

  /// Unidad inicial en Mayoreo / Medio Mayoreo: la de empaque (CAJA, SACO,
  /// PAQUETE, BULTO, BOLSA); si el codigo escaneado ya es de empaque se usa
  /// esa. Sin unidad de empaque, la del codigo escaneado.
  UnitOfMeasure? get defaultWholesaleUnit {
    final units = pricedUnits;
    if (units.isEmpty) return null;
    final scanned = units.where((u) => u.isDefault).firstOrNull;
    if (scanned != null && scanned.isPackage) return scanned;
    return units.where((u) => u.isPackage).firstOrNull ??
        scanned ??
        units.first;
  }

  /// Producto para Mayoreo / Medio Mayoreo: sin promocion (no aplican) y con
  /// la unidad de empaque por defecto.
  Product forWholesale() {
    final unit = defaultWholesaleUnit;
    final base = _copy(promotion: null);
    return unit == null ? base : base.withUnit(unit);
  }

  /// Copia con el precio de la unidad elegida.
  Product withUnit(UnitOfMeasure unit) => _copy(
    price: unit.price,
    priceWithTax: unit.priceWithTax,
    promotion: promotion,
    selectedUnit: unit,
  );

  /// Texto del precio en la etiqueta / pantalla.
  String get priceLabel => '\$ ${priceWithTax.toStringAsFixed(2)}';

  /// Codigo de la unidad a imprimir en la etiqueta (null = no se imprime).
  String? get unitLabel {
    final code = selectedUnit?.baseCode.trim();
    return (code == null || code.isEmpty) ? null : code;
  }

  // copyWith no permite poner promocion / unidad en null.
  Product _copy({
    double? price,
    double? priceWithTax,
    required Promotion? promotion,
    UnitOfMeasure? selectedUnit,
  }) {
    return Product(
      itemCode: itemCode,
      itemName: itemName,
      codeBar: codeBar,
      foreignName: foreignName,
      price: price ?? this.price,
      priceWithTax: priceWithTax ?? this.priceWithTax,
      currency: currency,
      priceList: priceList,
      taxRate: taxRate,
      availableUOMs: availableUOMs,
      promotion: promotion,
      selectedUnit: selectedUnit ?? this.selectedUnit,
    );
  }

  /// Título para la etiqueta. Como la etiqueta se imprime con la UOM por
  /// defecto, se usa ForeignName; si viene vacío, ItemName (misma regla que
  /// la app de escritorio).
  String get labelTitle =>
      foreignName.trim().isNotEmpty ? foreignName.trim() : itemName;

  @override
  String toString() {
    return 'Product{itemCode: $itemCode, itemName: $itemName, price: $price}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product &&
          runtimeType == other.runtimeType &&
          itemCode == other.itemCode;

  @override
  int get hashCode => itemCode.hashCode;
}

// Modelo para las unidades de medida
class UnitOfMeasure {
  /// Prefijos de unidades de empaque: CAJA24, CAJA1000, SACO25, BOLSA...
  static final packagePattern = RegExp(
    r'^(CAJA|SACO|PAQUETE|BULTO|BOLSA)',
    caseSensitive: false,
  );

  final String baseCode;
  final String? uomName;
  final int uomEntry;
  final double baseQty;
  final bool isDefault;
  final double price;
  final double priceWithTax;

  UnitOfMeasure({
    required this.baseCode,
    this.uomName,
    this.uomEntry = 0,
    required this.baseQty,
    required this.isDefault,
    this.price = 0,
    this.priceWithTax = 0,
  });

  factory UnitOfMeasure.empty() {
    return UnitOfMeasure(baseCode: '', baseQty: 0, isDefault: false);
  }

  factory UnitOfMeasure.fromJson(Map<String, dynamic> json) {
    return UnitOfMeasure(
      baseCode: json['BaseCode']?.toString() ?? '',
      uomName: json['UomName']?.toString(),
      uomEntry: Product._parseInt(json['UomEntry']),
      baseQty: Product._parseDouble(json['BaseQty']),
      isDefault: _parseBool(json['IsDefault']),
      price: Product._parseDouble(json['Price']),
      priceWithTax: Product._parseDouble(json['PriceWithTax']),
    );
  }
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      final str = value.toLowerCase().trim();
      return str == 'true' || str == '1' || str == 'yes';
    }
    if (value is int) return value != 0;
    return false;
  }

  /// Unidad de empaque (CAJA, SACO, PAQUETE, BULTO, BOLSA + contenido).
  bool get isPackage => packagePattern.hasMatch(baseCode.trim());

  /// Misma unidad (por UomEntry, o por codigo si no viene UomEntry).
  bool sameAs(UnitOfMeasure? other) =>
      other != null &&
      (uomEntry != 0 && other.uomEntry != 0
          ? uomEntry == other.uomEntry
          : baseCode == other.baseCode);

  Map<String, dynamic> toJson() {
    return {
      'BaseCode': baseCode,
      'UomName': uomName,
      'UomEntry': uomEntry,
      'BaseQty': baseQty,
      'IsDefault': isDefault,
      'Price': price,
      'PriceWithTax': priceWithTax,
    };
  }

  UnitOfMeasure copyWith({
    String? baseCode,
    String? uomName,
    int? uomEntry,
    double? baseQty,
    bool? isDefault,
    double? price,
    double? priceWithTax,
  }) {
    return UnitOfMeasure(
      baseCode: baseCode ?? this.baseCode,
      uomName: uomName ?? this.uomName,
      uomEntry: uomEntry ?? this.uomEntry,
      baseQty: baseQty ?? this.baseQty,
      isDefault: isDefault ?? this.isDefault,
      price: price ?? this.price,
      priceWithTax: priceWithTax ?? this.priceWithTax,
    );
  }

  @override
  String toString() {
    return 'UnitOfMeasure{baseCode: $baseCode, baseQty: $baseQty, isDefault: $isDefault}';
  }
}

// Modelo para las promociones
class Promotion {
  final String promotionCode;
  final String promotionType;
  final String promotionTypeDescription;
  final int hierarchy;
  final String status;
  final String startDate;
  final String endDate;
  final String warehouses;
  final String itemCode;
  final String itemName;
  final String? codeBar;
  final double price;
  final double priceWithTax;
  final double itemsToGetCount;
  final double itemsToPayCount;
  final int discountQty;
  final double discountRate;

  Promotion({
    required this.promotionCode,
    required this.promotionType,
    required this.promotionTypeDescription,
    required this.hierarchy,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.warehouses,
    required this.itemCode,
    required this.itemName,
    this.codeBar,
    required this.price,
    required this.priceWithTax,
    required this.itemsToGetCount,
    required this.itemsToPayCount,
    required this.discountQty,
    required this.discountRate,
  });
  // Constructor para crear una Promotion vacía
  factory Promotion.empty() {
    return Promotion(
      promotionCode: '',
      promotionType: '',
      promotionTypeDescription: '',
      hierarchy: 0,
      status: '',
      startDate: '',
      endDate: '',
      warehouses: '',
      itemCode: '',
      itemName: '',
      codeBar: null,
      price: 0.0,
      priceWithTax: 0.0,
      itemsToGetCount: 0,
      itemsToPayCount: 0,
      discountQty: 0,
      discountRate: 0.0,
    );
  }

  factory Promotion.fromJson(Map<String, dynamic> json) {
    return Promotion(
      promotionCode: json['PromotionCode']?.toString() ?? '',
      promotionType: json['PromotionType']?.toString() ?? '',
      promotionTypeDescription:
          json['PromotionTypeDescription']?.toString() ?? '',
      hierarchy: Product._parseInt(json['Hierarchy']),
      status: json['Status']?.toString() ?? '',
      startDate: json['StartDate']?.toString() ?? '',
      endDate: json['EndDate']?.toString() ?? '',
      warehouses: json['Warehouses']?.toString() ?? '',
      itemCode: json['ItemCode']?.toString() ?? '',
      itemName: json['ItemName']?.toString() ?? '',
      codeBar: json['CodeBars']?.toString(),
      price: Product._parseDouble(json['Price']),
      priceWithTax: Product._parseDouble(json['PriceWithTax']),
      itemsToGetCount: Product._parseDouble(json['ItemsToGetCount']),
      itemsToPayCount: Product._parseDouble(json['ItemsToPayCount']),
      discountQty: Product._parseInt(json['DiscountQty']),
      discountRate: Product._parseDouble(json['DiscountRate']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'PromotionCode': promotionCode,
      'PromotionType': promotionType,
      'PromotionTypeDescription': promotionTypeDescription,
      'Hierarchy': hierarchy,
      'Status': status,
      'StartDate': startDate,
      'EndDate': endDate,
      'Warehouses': warehouses,
      'ItemCode': itemCode,
      'ItemName': itemName,
      'CodeBars': codeBar,
      'Price': price,
      'PriceWithTax': priceWithTax,
      'ItemsToGetCount': itemsToGetCount,
      'ItemsToPayCount': itemsToPayCount,
      'DiscountQty': discountQty,
      'DiscountRate': discountRate,
    };
  }

  bool get isActive => status.toUpperCase() == 'ACTIVA';

  bool isValidForDate(DateTime date) {
    try {
      if (startDate.length < 8 || endDate.length < 8) return false;

      final start = DateTime.parse(
        '${startDate.substring(0, 4)}-${startDate.substring(4, 6)}-${startDate.substring(6, 8)}',
      );
      final end = DateTime.parse(
        '${endDate.substring(0, 4)}-${endDate.substring(4, 6)}-${endDate.substring(6, 8)}',
      );

      return date.isAfter(start.subtract(Duration(days: 1))) &&
          date.isBefore(end.add(Duration(days: 1)));
    } catch (e) {
      return false;
    }
  }

  List<String> get warehouseList =>
      warehouses.split(', ').map((e) => e.trim()).toList();

  Promotion copyWith({
    String? promotionCode,
    String? promotionType,
    String? promotionTypeDescription,
    int? hierarchy,
    String? status,
    String? startDate,
    String? endDate,
    String? warehouses,
    String? itemCode,
    String? itemName,
    String? codeBar,
    double? price,
    double? priceWithTax,
    double? itemsToGetCount,
    double? itemsToPayCount,
    int? discountQty,
    double? discountRate,
  }) {
    return Promotion(
      promotionCode: promotionCode ?? this.promotionCode,
      promotionType: promotionType ?? this.promotionType,
      promotionTypeDescription:
          promotionTypeDescription ?? this.promotionTypeDescription,
      hierarchy: hierarchy ?? this.hierarchy,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      warehouses: warehouses ?? this.warehouses,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      codeBar: codeBar ?? this.codeBar,
      price: price ?? this.price,
      priceWithTax: priceWithTax ?? this.priceWithTax,
      itemsToGetCount: itemsToGetCount ?? this.itemsToGetCount,
      itemsToPayCount: itemsToPayCount ?? this.itemsToPayCount,
      discountQty: discountQty ?? this.discountQty,
      discountRate: discountRate ?? this.discountRate,
    );
  }

  @override
  String toString() {
    return 'Promotion{promotionCode: $promotionCode, status: $status, price: $price}';
  }
}
