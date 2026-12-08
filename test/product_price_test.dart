import 'package:flutter_test/flutter_test.dart';
import 'package:md_codebar_scanner/models/price_list_type.dart';
import 'package:md_codebar_scanner/services/api_service.dart';
import 'package:md_codebar_scanner/services/product_service.dart';

void main() {
  const server = 'http://api.test/api';

  group('ProductService.buildPriceUrl', () {
    test('manda el tipo de venta en sucursales MA / CE', () {
      final url = ProductService.buildPriceUrl(
        server,
        'S24',
        '7501055300075',
        PriceListType.medioMayoreo,
      );
      expect(
        url,
        'http://api.test/api/v2/products/7501055300075/price'
        '?warehouseId=S24&searchBy=codebar&saleType=medio_mayoreo',
      );
    });

    test('mayoreo', () {
      final uri = Uri.parse(
        ProductService.buildPriceUrl(
          server,
          'S24',
          '123',
          PriceListType.mayoreo,
        ),
      );
      expect(uri.queryParameters['saleType'], 'mayoreo');
    });

    test('menudeo no manda saleType', () {
      final uri = Uri.parse(
        ProductService.buildPriceUrl(
          server,
          ' S11 ',
          '123',
          PriceListType.menudeo,
        ),
      );
      expect(uri.queryParameters['warehouseId'], 'S11');
      expect(uri.queryParameters.containsKey('saleType'), isFalse);
    });

    test('escapa el codigo', () {
      final url = ProductService.buildPriceUrl(
        server,
        'S24',
        'A/B 1',
        PriceListType.mayoreo,
      );
      expect(url, contains('/v2/products/A%2FB%201/price?'));
    });
  });

  group('ProductService.configErrorMessage', () {
    ApiResponse<Object> error(int status, Map<String, dynamic> body) =>
        ApiResponse.error(
          message: body['Message'] as String? ?? 'x',
          statusCode: status,
          rawResponse: body,
        );

    test('422 sin lista de precios devuelve el mensaje del API', () {
      final r = error(422, {
        'Code': 'PRICE_LIST_NOT_CONFIGURED',
        'Message':
            'La sucursal S05 no tiene lista de precios configurada para Medio Mayoreo',
      });
      expect(r.errorCode, 'PRICE_LIST_NOT_CONFIGURED');
      expect(
        ProductService.configErrorMessage(r),
        contains('no tiene lista de precios'),
      );
    });

    test('producto no encontrado no es error de configuracion', () {
      final r = error(404, {
        'Code': 'PRODUCT_NOT_FOUND',
        'Message': 'Producto con codebar: 1 no encontrado',
      });
      expect(ProductService.configErrorMessage(r), isNull);
    });

    test('sin cuerpo JSON no hay codigo', () {
      final r = ApiResponse<Object>.error(message: 'x', statusCode: 500);
      expect(r.errorCode, isNull);
      expect(ProductService.configErrorMessage(r), isNull);
    });
  });
}
