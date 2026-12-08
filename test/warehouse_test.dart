import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:md_codebar_scanner/models/price_list_type.dart';
import 'package:md_codebar_scanner/models/warehouse_model.dart';
import 'package:md_codebar_scanner/services/warehouse_service.dart';
import 'package:md_codebar_scanner/utils/constants.dart';
import 'package:md_codebar_scanner/utils/storage_helper.dart';
import 'package:md_codebar_scanner/widgets/price_list_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _apiJson = [
  {'WhsCode': 'S11', 'WhsName': 'Tienda 11', 'U_TIPOALM': 'ME', 'Series': '12'},
  {
    'WhsCode': 'S16',
    'WhsName': 'Mayoreo 16',
    'U_TIPOALM': 'MA',
    'Series': '17',
  },
  {'WhsCode': 'S20', 'WhsName': 'Cedis', 'U_TIPOALM': 'CE', 'Series': 20},
  {'WhsCode': 'S30', 'WhsName': 'Sin tipo', 'Series': '30'},
];

void main() {
  group('Warehouse', () {
    final list = Warehouse.listFromJson(_apiJson);

    test('lee los campos del API, incluido U_TIPOALM', () {
      expect(list, hasLength(4));
      expect(list[1].whsCode, 'S16');
      expect(list[1].whsName, 'Mayoreo 16');
      expect(list[1].tipoAlm, 'MA');
      expect(list[1].series, '17');
      expect(list[2].series, '20'); // numerico -> texto
      expect(list[1].label, 'S16 - Mayoreo 16');
    });

    test('ME y vacio son menudeo; MA y CE permiten lista de precios', () {
      expect(list[0].esMenudeo, isTrue);
      expect(list[3].esMenudeo, isTrue);
      expect(list[1].permiteListaPrecios, isTrue);
      expect(list[2].permiteListaPrecios, isTrue);
    });

    test('acepta un solo objeto y descarta filas sin codigo', () {
      expect(Warehouse.listFromJson(_apiJson.first), hasLength(1));
      expect(
        Warehouse.listFromJson([
          {'WhsName': 'x'},
        ]),
        isEmpty,
      );
      expect(Warehouse.listFromJson(null), isEmpty);
    });

    test('ordena por codigo con el numero como numero', () {
      final sorted = Warehouse.listFromJson([
        {'WhsCode': 'S77', 'WhsName': 'a'},
        {'WhsCode': 'S9', 'WhsName': 'b'},
        {'WhsCode': 'S05', 'WhsName': 'c'},
        {'WhsCode': 'CEDIS', 'WhsName': 'd'},
        {'WhsCode': 'S10', 'WhsName': 'e'},
      ]);
      expect(sorted.map((w) => w.whsCode), [
        'CEDIS',
        'S05',
        'S9',
        'S10',
        'S77',
      ]);
    });

    test('find no distingue mayusculas ni espacios', () {
      expect(Warehouse.find(list, ' s16 ')?.whsCode, 'S16');
      expect(Warehouse.find(list, 'S99'), isNull);
    });
  });

  group('PriceListType.resolve', () {
    const me = Warehouse(whsCode: 'S11', whsName: '', tipoAlm: 'ME');
    const ma = Warehouse(whsCode: 'S16', whsName: '', tipoAlm: 'MA');

    test('menudeo o sucursal desconocida -> menudeo', () {
      expect(
        PriceListType.resolve(me, PriceListType.medioMayoreo),
        PriceListType.menudeo,
      );
      expect(
        PriceListType.resolve(null, PriceListType.mayoreo),
        PriceListType.menudeo,
      );
    });

    test('mayoreo por defecto; respeta la eleccion guardada', () {
      expect(PriceListType.resolve(ma, null), PriceListType.mayoreo);
      expect(
        PriceListType.resolve(ma, PriceListType.menudeo),
        PriceListType.mayoreo,
      );
      expect(
        PriceListType.resolve(ma, PriceListType.medioMayoreo),
        PriceListType.medioMayoreo,
      );
    });

    test('valor guardado', () {
      expect(
        PriceListType.fromValue('medio_mayoreo'),
        PriceListType.medioMayoreo,
      );
      expect(PriceListType.fromValue('otro'), isNull);
    });
  });

  group('WarehouseService.fetch', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefsServidor: 'http://api.test/api',
        AppConstants.prefsToken: 'jwt-123',
      });
    });

    test('consulta /Warehouse/list con el token y guarda la lista', () async {
      late http.Request sent;
      final client = MockClient((request) async {
        sent = request;
        return http.Response(jsonEncode(_apiJson), 200);
      });

      final result = await WarehouseService.fetch(client: client);

      expect(sent.url.toString(), 'http://api.test/api/Warehouse/list');
      expect(sent.headers['Authorization'], 'Bearer jwt-123');
      expect(result.fromCache, isFalse);
      expect(result.warehouses, hasLength(4));
      expect(await StorageHelper.getWarehouses(), hasLength(4));
    });

    test('si el API falla devuelve la ultima lista guardada', () async {
      await StorageHelper.saveWarehouses(Warehouse.listFromJson(_apiJson));
      final client = MockClient((_) async => http.Response('', 401));

      final result = await WarehouseService.fetch(client: client);

      expect(result.fromCache, isTrue);
      expect(result.error, contains('401'));
      expect(result.warehouses.map((w) => w.whsCode), contains('S16'));
    });

    test('sin red y sin cache devuelve lista vacia sin lanzar', () async {
      final client = MockClient((_) async => throw http.ClientException('x'));

      final result = await WarehouseService.fetch(client: client);

      expect(result.fromCache, isTrue);
      expect(result.warehouses, isEmpty);
    });
  });

  group('StorageHelper.getPriceListType', () {
    test('usa la eleccion solo si la sucursal no es menudeo', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefsSucursal: 'S16',
        AppConstants.prefsPriceListType: 'medio_mayoreo',
      });
      await StorageHelper.saveWarehouses(Warehouse.listFromJson(_apiJson));
      expect(
        await StorageHelper.getPriceListType(),
        PriceListType.medioMayoreo,
      );

      await StorageHelper.saveSucursal('S11');
      expect(await StorageHelper.getPriceListType(), PriceListType.menudeo);
    });
  });

  testWidgets('PriceListSelector muestra Mayoreo | Medio Mayoreo y cambia', (
    tester,
  ) async {
    PriceListType? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PriceListSelector(
            value: PriceListType.mayoreo,
            onChanged: (t) => changed = t,
          ),
        ),
      ),
    );

    expect(find.text('Tipo de Almacén'), findsOneWidget);
    expect(find.text('Mayoreo'), findsOneWidget);
    expect(find.text('Medio Mayoreo'), findsOneWidget);

    await tester.tap(find.text('Medio Mayoreo'));
    expect(changed, PriceListType.medioMayoreo);
  });
}
