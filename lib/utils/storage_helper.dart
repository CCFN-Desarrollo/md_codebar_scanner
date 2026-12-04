import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/price_list_type.dart';
import '../models/warehouse_model.dart';
import 'constants.dart';

class StorageHelper {
  static Future<void> saveSucursal(String sucursal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsSucursal, sucursal);
  }

  static Future<void> saveServidor(String servidor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsServidor, servidor);
  }

  static Future<String> getSucursal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefsSucursal) ?? '';
  }

  static Future<String> getServidor() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefsServidor) ??
        AppConstants.defaultServerApi;
  }

  static Future<String> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefsToken) ?? '';
  }

  /// Ultima lista de sucursales obtenida del API (vacia si nunca se obtuvo).
  static Future<List<Warehouse>> getWarehouses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.prefsWarehouses);
    if (raw == null || raw.isEmpty) return [];
    try {
      return Warehouse.listFromJson(jsonDecode(raw));
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveWarehouses(List<Warehouse> warehouses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.prefsWarehouses,
      jsonEncode(warehouses.map((w) => w.toJson()).toList()),
    );
  }

  /// Lista de precios guardada tal cual (null si nunca se eligio).
  static Future<PriceListType?> getSavedPriceListType() async {
    final prefs = await SharedPreferences.getInstance();
    return PriceListType.fromValue(
      prefs.getString(AppConstants.prefsPriceListType),
    );
  }

  /// Lista de precios efectiva para la sucursal configurada.
  /// Es el valor que debe usar la consulta de precios.
  static Future<PriceListType> getPriceListType() async {
    final sucursal = await getSucursal();
    final warehouse = Warehouse.find(await getWarehouses(), sucursal);
    return PriceListType.resolve(warehouse, await getSavedPriceListType());
  }

  static Future<void> savePriceListType(PriceListType type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsPriceListType, type.value);
  }
}
