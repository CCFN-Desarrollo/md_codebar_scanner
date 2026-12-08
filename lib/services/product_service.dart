import 'package:md_codebar_scanner/repositories/product_repository.dart';
import 'package:md_codebar_scanner/services/api_service.dart';
import 'package:md_codebar_scanner/utils/storage_helper.dart';

import '../models/price_list_type.dart';
import '../models/product_model.dart';
import '../utils/constants.dart';

class ProductService {
  /// Codigos de error del API de precio que se deben mostrar tal cual
  /// (no son "producto no encontrado").
  static const configErrorCodes = {
    'PRICE_LIST_NOT_CONFIGURED',
    'WAREHOUSE_NOT_FOUND',
    'INVALID_SALE_TYPE',
  };

  static Future<ApiResponse<Product>> getCode(String sku) async {
    await Future.delayed(Duration(milliseconds: 500));
    final servidor = await StorageHelper.getServidor();
    final sucursal = await StorageHelper.getSucursal();
    final saleType = await StorageHelper.getPriceListType();

    final result = await ProductRepository.getProduct(
      buildPriceUrl(servidor, sucursal, sku, saleType),
    );
    return forSaleType(result, saleType);
  }

  /// En Mayoreo / Medio Mayoreo no aplican promociones y la etiqueta inicia
  /// con la unidad de empaque (CAJA, SACO...); en menudeo no cambia nada.
  static ApiResponse<Product> forSaleType(
    ApiResponse<Product> result,
    PriceListType saleType,
  ) {
    final product = result.data;
    if (!result.isSuccess ||
        product == null ||
        saleType == PriceListType.menudeo) {
      return result;
    }
    return ApiResponse.success(
      product.forWholesale(),
      statusCode: result.statusCode,
      message: result.message,
    );
  }

  /// Sucursal y tipo de venta con los que se consultan los precios, ej.
  /// `S24|medio_mayoreo`. Si cambia, los precios guardados ya no aplican.
  static Future<String> priceContext() async {
    final sucursal = await StorageHelper.getSucursal();
    final saleType = await StorageHelper.getPriceListType();
    return contextKey(sucursal, saleType);
  }

  static String contextKey(String sucursal, PriceListType saleType) =>
      '${sucursal.trim().toUpperCase()}|${saleType.value}';

  /// GET v2/Products/{codigo}/price: el API decide la lista segun el tipo de
  /// almacen (ME -> 3/8) y el tipo de venta (MA/CE -> mayoreo | medio_mayoreo).
  static String buildPriceUrl(
    String servidor,
    String sucursal,
    String code,
    PriceListType saleType,
  ) {
    final query = <String, String>{
      'warehouseId': sucursal.trim(),
      'searchBy': 'codebar',
      // En menudeo el API ignora el tipo de venta: no se manda.
      if (saleType != PriceListType.menudeo) 'saleType': saleType.value,
    };
    final path =
        '${AppConstants.priceEndpoint}/${Uri.encodeComponent(code.trim())}/price';
    return '$servidor$path?${Uri(queryParameters: query).query}';
  }

  /// Mensaje del API cuando el error es de configuracion de la sucursal
  /// (ej. sin lista de precios para Medio Mayoreo); null si es otro error.
  static String? configErrorMessage(ApiResponse response) {
    if (!configErrorCodes.contains(response.errorCode)) return null;
    final message = response.message;
    return (message == null || message.isEmpty) ? null : message;
  }
}
