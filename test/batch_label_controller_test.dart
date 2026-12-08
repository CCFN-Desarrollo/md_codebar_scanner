import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:md_codebar_scanner/models/batch_label_item.dart';
import 'package:md_codebar_scanner/models/product_model.dart';
import 'package:md_codebar_scanner/services/api_service.dart';
import 'package:md_codebar_scanner/services/batch_label_controller.dart';
import 'package:md_codebar_scanner/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _product(String itemCode, String codeBar) {
  return Product.empty().copyWith(
    itemCode: itemCode,
    itemName: 'PRODUCTO $itemCode',
    codeBar: codeBar,
    priceWithTax: 10,
  );
}

/// Catálogo falso: código de barras → producto.
ProductLookup _lookup(Map<String, Product> catalog) {
  return (code) async {
    final product = catalog[code];
    return product != null
        ? ApiResponse.success(product)
        : ApiResponse.error(message: 'No encontrado', statusCode: 404);
  };
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  final catalog = {
    '111': _product('A1', '111'),
    '222': _product('B2', '222'),
    '333': _product('A1', '333'), // otro código del mismo artículo A1
  };

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('agrega con valores por defecto y resuelve el producto', () async {
    final batch = BatchLabelController(lookup: _lookup(catalog));

    expect(batch.addScan('111'), BatchScanResult.added);
    expect(batch.items.single.status, BatchItemStatus.loading);

    await _settle();

    final item = batch.items.single;
    expect(item.isReady, isTrue);
    expect(item.product!.itemCode, 'A1');
    expect(item.front, 1);
    expect(item.copies, 1);
    expect(batch.totalLabels, 1);
  });

  test(
    're-escanear el mismo código suma una impresión hasta el máximo',
    () async {
      final batch = BatchLabelController(lookup: _lookup(catalog));
      batch.addScan('111');
      await _settle();

      expect(batch.addScan('111'), BatchScanResult.incremented);
      expect(batch.items.single.copies, 2);

      for (var i = 0; i < 20; i++) {
        batch.addScan('111');
      }
      expect(batch.items.single.copies, AppConstants.batchMaxCopies);
      expect(batch.addScan('111'), BatchScanResult.maxReached);
      expect(batch.items, hasLength(1));
    },
  );

  test(
    'otro código del mismo artículo se fusiona sumando impresiones',
    () async {
      final batch = BatchLabelController(lookup: _lookup(catalog));
      batch.addScan('111');
      await _settle();
      batch.addScan('333');
      await _settle();

      expect(batch.items, hasLength(1));
      expect(batch.items.single.code, '111');
      expect(batch.items.single.copies, 2);
    },
  );

  test('código no encontrado queda con error y no cuenta etiquetas', () async {
    final batch = BatchLabelController(lookup: _lookup(catalog));
    batch.addScan('999');
    await _settle();

    final item = batch.items.single;
    expect(item.status, BatchItemStatus.error);
    expect(item.errorMessage, AppConstants.errorProductNotFound);
    expect(batch.readyItems, isEmpty);
    expect(batch.totalLabels, 0);
  });

  test('aplicar a todos respeta los límites', () {
    final batch = BatchLabelController(lookup: _lookup(catalog));
    batch.addScan('111');
    batch.addScan('222');

    batch.applyToAll(front: 3, copies: 50);

    expect(batch.items.every((i) => i.front == 3), isTrue);
    expect(
      batch.items.every((i) => i.copies == AppConstants.batchMaxCopies),
      isTrue,
    );
  });

  test('la lista se guarda y se recupera; eliminar lista la borra', () async {
    final batch = BatchLabelController(lookup: _lookup(catalog));
    batch.addScan('111');
    batch.addScan('222');
    await _settle();
    batch.setCopies(batch.items.last, 4); // '111' quedó al final
    await _settle();

    final restored = BatchLabelController(lookup: _lookup(catalog));
    await restored.load();

    expect(restored.items.map((i) => i.code), ['222', '111']);
    expect(restored.items.every((i) => i.isReady), isTrue);
    expect(restored.items.last.copies, 4);
    expect(restored.totalLabels, 5);

    restored.clear();
    await _settle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppConstants.prefsBatchLabels), isNull);
  });

  test('renglones pendientes se vuelven a consultar al cargar', () async {
    SharedPreferences.setMockInitialValues({
      AppConstants.prefsBatchLabels: jsonEncode([
        {
          'code': '222',
          'product': null,
          'error': null,
          'front': 2,
          'copies': 3,
        },
      ]),
    });

    final batch = BatchLabelController(lookup: _lookup(catalog));
    await batch.load();
    await _settle();

    final item = batch.items.single;
    expect(item.isReady, isTrue);
    expect(item.front, 2);
    expect(item.copies, 3);
  });

  group('precios por sucursal y tipo de venta', () {
    // Precio distinto segun el tipo de venta vigente al consultar.
    var context = 'S24|mayoreo';
    final calls = <String>[];
    ProductLookup lookupByContext() => (code) async {
      calls.add('$code@$context');
      final price = context.endsWith('medio_mayoreo') ? 20.0 : 10.0;
      return ApiResponse.success(catalog[code]!.copyWith(priceWithTax: price));
    };
    BatchLabelController controller() => BatchLabelController(
      lookup: lookupByContext(),
      priceContext: () async => context,
    );

    setUp(() {
      context = 'S24|mayoreo';
      calls.clear();
    });

    test('mismo contexto: no se vuelve a consultar', () async {
      final batch = controller();
      batch.addScan('111');
      await _settle();

      calls.clear();
      final restored = controller();
      await restored.load();
      await _settle();

      expect(calls, isEmpty);
      expect(restored.items.single.product!.priceWithTax, 10.0);
    });

    test('otro tipo de venta: se vuelve a consultar con el nuevo', () async {
      final batch = controller();
      batch.addScan('111');
      batch.addScan('222');
      await _settle();
      batch.setFront(batch.items.first, 4);
      batch.setCopies(batch.items.first, 3);
      await _settle();

      context = 'S24|medio_mayoreo';
      calls.clear();
      final restored = controller();
      await restored.load();
      await _settle();

      expect(
        calls,
        unorderedEquals(['111@S24|medio_mayoreo', '222@S24|medio_mayoreo']),
      );
      expect(restored.items.every((i) => i.isReady), isTrue);
      expect(
        restored.items.every((i) => i.product!.priceWithTax == 20.0),
        isTrue,
      );
      expect(restored.items.first.front, 4);
      expect(restored.items.first.copies, 3);
      expect(restored.items.first.priceContext, 'S24|medio_mayoreo');
    });

    test(
      'lista guardada sin contexto (version anterior) se actualiza',
      () async {
        SharedPreferences.setMockInitialValues({
          AppConstants.prefsBatchLabels: jsonEncode([
            {
              'code': '111',
              'product': catalog['111']!.toJson(),
              'front': 1,
              'copies': 1,
            },
          ]),
        });
        final batch = controller();
        await batch.load();
        await _settle();

        expect(calls, ['111@S24|mayoreo']);
        expect(batch.items.single.priceContext, 'S24|mayoreo');
      },
    );

    test('conserva la unidad elegida al actualizar', () async {
      UnitOfMeasure uom(String code, double price, {bool scanned = false}) =>
          UnitOfMeasure(
            baseCode: code,
            baseQty: 1,
            isDefault: scanned,
            price: price,
            priceWithTax: price,
          );
      Product withUnits(double factor) => catalog['111']!
          .copyWith(
            availableUOMs: [
              uom('PZ', 10 * factor, scanned: true),
              uom('CAJA24', 240 * factor),
            ],
          )
          .forWholesale();

      final batch = BatchLabelController(
        lookup: (_) async => ApiResponse.success(
          withUnits(context.endsWith('medio_mayoreo') ? 2 : 1),
        ),
        priceContext: () async => context,
      );
      batch.addScan('111');
      await _settle();
      final item = batch.items.single;
      batch.setUnit(item, item.product!.pricedUnits.first); // PZ
      await _settle();

      context = 'S24|medio_mayoreo';
      final restored = BatchLabelController(
        lookup: (_) async => ApiResponse.success(withUnits(2)),
        priceContext: () async => context,
      );
      await restored.load();
      await _settle();

      final product = restored.items.single.product!;
      expect(product.unitLabel, 'PZ');
      expect(product.priceWithTax, 20.0);
    });
  });

  test('un renglón eliminado mientras se consulta no reaparece', () async {
    final completer = Completer<ApiResponse<Product>>();
    final batch = BatchLabelController(lookup: (_) => completer.future);

    batch.addScan('111');
    batch.remove(batch.items.single);
    completer.complete(ApiResponse.success(catalog['111']!));
    await _settle();

    expect(batch.isEmpty, isTrue);
  });
}
