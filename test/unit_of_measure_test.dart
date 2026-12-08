import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:md_codebar_scanner/models/batch_label_item.dart';
import 'package:md_codebar_scanner/models/price_list_type.dart';
import 'package:md_codebar_scanner/models/product_model.dart';
import 'package:md_codebar_scanner/services/api_service.dart';
import 'package:md_codebar_scanner/services/batch_label_controller.dart';
import 'package:md_codebar_scanner/services/product_service.dart';
import 'package:md_codebar_scanner/services/zebra_print_service.dart';
import 'package:md_codebar_scanner/widgets/unit_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Coca-Cola en S24 mayoreo (lista 8), escaneada por pieza, con promocion.
Map<String, dynamic> _json({
  List<Map<String, dynamic>>? uoms,
  bool withPromotion = true,
}) => {
  'ItemCode': 'A0116009',
  'ItemName': 'REFRESCO COCA COLA 600 ML',
  'CodeBars': '7501055300075',
  'ForeignName': 'COCA COLA 600ML',
  'Price': 18.71,
  'PriceWithTax': 21.704,
  'TaxRate': 16,
  'AvailableUOMs':
      uoms ??
      [
        {
          'BaseCode': 'PZ',
          'UomEntry': 1,
          'BaseQty': 1.0,
          'IsDefault': true,
          'Price': 18.71,
          'PriceWithTax': 21.704,
        },
        {
          'BaseCode': 'CAJA24',
          'UomEntry': 24,
          'BaseQty': 24.0,
          'IsDefault': false,
          'Price': 449.04,
          'PriceWithTax': 520.896,
        },
      ],
  if (withPromotion)
    'Promotion': {
      'PromotionCode': 'P1',
      'PromotionType': 'PU',
      'Status': 'ACTIVA',
      'Price': 15.0,
    },
};

Map<String, dynamic> _uom(String code, {bool scanned = false}) => {
  'BaseCode': code,
  'BaseQty': 1,
  'IsDefault': scanned,
  'Price': 1,
  'PriceWithTax': 1.16,
};

void main() {
  group('UnitOfMeasure', () {
    test('lee UomEntry, BaseQty decimal y precios', () {
      final caja = Product.fromJson(_json()).availableUOMs[1];
      expect(caja.uomEntry, 24);
      expect(caja.baseQty, 24.0);
      expect(caja.price, 449.04);
      expect(caja.priceWithTax, 520.896);
    });

    test('unidades de empaque por prefijo', () {
      for (final code in [
        'CAJA24',
        'CAJA1000',
        'caja104',
        'SACO25',
        'PAQUETE6',
        'BULTO',
        'BOLSA10',
      ]) {
        expect(
          UnitOfMeasure(baseCode: code, baseQty: 1, isDefault: false).isPackage,
          isTrue,
          reason: code,
        );
      }
      for (final code in ['PZ', 'KG', 'MEDIACAJA', 'LITRO']) {
        expect(
          UnitOfMeasure(baseCode: code, baseQty: 1, isDefault: false).isPackage,
          isFalse,
          reason: code,
        );
      }
    });
  });

  group('Product.forWholesale', () {
    test('inicia en la caja, con su precio, y sin promocion', () {
      final p = Product.fromJson(_json()).forWholesale();
      expect(p.selectedUnit!.baseCode, 'CAJA24');
      expect(p.price, 449.04);
      expect(p.priceWithTax, 520.896);
      expect(p.promotion, isNull);
      expect(p.canChooseUnit, isTrue);
      expect(p.unitLabel, 'CAJA24');
      expect(p.priceLabel, '\$ 520.90');
    });

    test('si se escaneo una unidad de empaque se queda esa', () {
      final p = Product.fromJson(
        _json(
          uoms: [_uom('PZ'), _uom('CAJA12'), _uom('CAJA24', scanned: true)],
        ),
      ).forWholesale();
      expect(p.selectedUnit!.baseCode, 'CAJA24');
    });

    test('con varias cajas toma la primera en orden de SAP', () {
      final p = Product.fromJson(
        _json(
          uoms: [_uom('PZ', scanned: true), _uom('CAJA12'), _uom('CAJA24')],
        ),
      ).forWholesale();
      expect(p.selectedUnit!.baseCode, 'CAJA12');
    });

    test('sin unidad de empaque usa la escaneada', () {
      final p = Product.fromJson(
        _json(uoms: [_uom('KG'), _uom('PZ', scanned: true)]),
      ).forWholesale();
      expect(p.selectedUnit!.baseCode, 'PZ');
    });

    test('una sola unidad: no hay selector', () {
      final p = Product.fromJson(
        _json(uoms: [_uom('PZ', scanned: true)]),
      ).forWholesale();
      expect(p.canChooseUnit, isFalse);
    });

    test('withUnit cambia precio y se conserva al guardar', () {
      final mayoreo = Product.fromJson(_json()).forWholesale();
      final pieza = mayoreo.withUnit(mayoreo.availableUOMs.first);
      expect(pieza.priceWithTax, 21.704);
      expect(pieza.unitLabel, 'PZ');

      final restored = Product.fromJson(
        jsonDecode(jsonEncode(pieza.toJson())) as Map<String, dynamic>,
      );
      expect(restored.unitLabel, 'PZ');
      expect(restored.priceWithTax, 21.704);
      expect(restored.promotion, isNull);
      expect(restored.canChooseUnit, isTrue);
    });
  });

  group('ProductService.forSaleType', () {
    final response = ApiResponse.success(Product.fromJson(_json()));

    test('menudeo no cambia: promocion y unidad escaneada', () {
      final p = ProductService.forSaleType(
        response,
        PriceListType.menudeo,
      ).data!;
      expect(p.promotion, isNotNull);
      expect(p.selectedUnit, isNull);
      expect(p.unitLabel, isNull);
      expect(p.canChooseUnit, isFalse);
    });

    test('mayoreo y medio mayoreo: caja y sin promocion', () {
      for (final t in PriceListType.seleccionables) {
        final p = ProductService.forSaleType(response, t).data!;
        expect(p.unitLabel, 'CAJA24');
        expect(p.promotion, isNull);
      }
    });

    test('mayoreo y medio mayoreo ofrecen todas las unidades', () {
      final r = ApiResponse.success(
        Product.fromJson(
          _json(
            uoms: [
              _uom('PZ', scanned: true),
              _uom('PQ'),
              _uom('KG'),
              _uom('CAJA24'),
            ],
          ),
        ),
      );
      for (final t in PriceListType.seleccionables) {
        final p = ProductService.forSaleType(r, t).data!;
        expect(p.pricedUnits, hasLength(4));
        expect(p.unitLabel, 'CAJA24');
        expect(p.canChooseUnit, isTrue);
      }
    });

    test('los errores pasan igual', () {
      final error = ApiResponse<Product>.error(message: 'x', statusCode: 404);
      expect(
        ProductService.forSaleType(error, PriceListType.mayoreo),
        same(error),
      );
    });
  });

  group('Etiqueta', () {
    final now = DateTime(2026, 12, 8);

    test('ZPL imprime la unidad bajo el precio', () {
      final zpl = ZebraPrintService.buildProductLabelZpl(
        Product.fromJson(_json()).forWholesale(),
        1,
        1,
        now: now,
      );
      expect(zpl, contains('^FD\$ 520.90^FS'));
      expect(zpl, contains('^FDCAJA24^FS'));
    });

    test('ZPL en menudeo no imprime unidad', () {
      final zpl = ZebraPrintService.buildProductLabelZpl(
        Product.fromJson(_json()),
        1,
        1,
        now: now,
      );
      expect(zpl, contains('^FD\$ 21.70^FS'));
      expect(zpl, isNot(contains('^FDPZ^FS')));
    });
  });

  group('BatchLabelController.setUnit', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('cambia la unidad del renglon', () async {
      final controller = BatchLabelController(
        lookup: (_) async =>
            ApiResponse.success(Product.fromJson(_json()).forWholesale()),
      );
      controller.addScan('7501055300075');
      await Future<void>.delayed(Duration.zero);

      final item = controller.items.single;
      expect(item.product!.unitLabel, 'CAJA24');

      controller.setUnit(item, item.product!.availableUOMs.first);
      expect(item.product!.unitLabel, 'PZ');
      expect(item.product!.priceWithTax, 21.704);

      final saved = BatchLabelItem.fromJson(
        jsonDecode(jsonEncode(item.toJson())) as Map<String, dynamic>,
      );
      expect(saved.product!.unitLabel, 'PZ');
    });
  });

  testWidgets('UnitSelector muestra las unidades con precio y cambia', (
    tester,
  ) async {
    final product = Product.fromJson(_json()).forWholesale();
    UnitOfMeasure? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitSelector(product: product, onChanged: (u) => changed = u),
        ),
      ),
    );

    expect(find.text('Unidad de Medida'), findsOneWidget);
    expect(find.text('PZ · \$21.70'), findsOneWidget);
    expect(find.text('CAJA24 · \$520.90'), findsOneWidget);

    await tester.tap(find.text('PZ · \$21.70'));
    expect(changed?.baseCode, 'PZ');
  });
}
