import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;

import '../models/warehouse_model.dart';
import '../utils/constants.dart';
import '../utils/storage_helper.dart';

class WarehouseListResult {
  final List<Warehouse> warehouses;

  /// true si el API fallo y la lista viene de la ultima consulta guardada.
  final bool fromCache;

  /// Motivo del fallo (vacio si la consulta al API fue correcta).
  final String error;

  const WarehouseListResult(
    this.warehouses, {
    this.fromCache = false,
    this.error = '',
  });
}

class WarehouseService {
  /// Consulta `GET {servidor}/Warehouse/list` con el token del login.
  ///
  /// Si responde bien, guarda la lista en SharedPreferences. Si falla (sin red,
  /// token vencido, etc.) devuelve la ultima lista guardada: nunca lanza.
  static Future<WarehouseListResult> fetch({http.Client? client}) async {
    final httpClient = client ?? http.Client();
    try {
      final servidor = await StorageHelper.getServidor();
      final token = await StorageHelper.getToken();
      final url = Uri.parse('$servidor${AppConstants.warehouseListEndpoint}');

      final response = await httpClient
          .get(
            url,
            headers: {
              'accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(Duration(seconds: AppConstants.warehouseListTimeout));

      if (response.statusCode != 200) {
        final motivo = response.statusCode == 401
            ? 'Sesion vencida (401): vuelve a iniciar sesion'
            : 'El servidor respondio ${response.statusCode}';
        return await _cache(motivo);
      }

      final warehouses = Warehouse.listFromJson(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
      if (warehouses.isEmpty) {
        return await _cache('El servidor no devolvio sucursales');
      }

      await StorageHelper.saveWarehouses(warehouses);
      return WarehouseListResult(warehouses);
    } catch (e) {
      log('Error consultando sucursales: $e');
      return await _cache('No se pudo consultar las sucursales');
    } finally {
      if (client == null) httpClient.close();
    }
  }

  static Future<WarehouseListResult> _cache(String error) async {
    log('Sucursales desde cache: $error');
    return WarehouseListResult(
      await StorageHelper.getWarehouses(),
      fromCache: true,
      error: error,
    );
  }
}
