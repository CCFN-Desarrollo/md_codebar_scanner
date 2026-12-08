class AppConstants {
  // Autenticación
  static const String correctPassword = "Chivas.2020";

  // Claves de SharedPreferences (son solo las CLAVES, no los valores)
  static const String prefsSucursal = 'sucursal_key';
  static const String prefsServidor = 'servidor_key';
  static const String prefsSelectedPrinter = 'selectedPrinterAddress';
  static const String prefsSelectedPrinterName = 'selectedPrinterName';
  static const String prefsPrinterType = 'printerType'; // bluetooth | endpoint
  static const String prefsPrintServiceUrl = 'printServiceUrl';
  static const String prefsServicePrinterBrand = 'servicePrinterBrand';
  static const String prefsToken = 'token'; // JWT del login
  static const String prefsWarehouses = 'warehousesCache'; // JSON de /Warehouse/list
  static const String prefsPriceListType = 'priceListType'; // menudeo | mayoreo | medio_mayoreo

  // Configuración UI
  static const int notFoundDisplayDuration = 5; // seconds
  static const int scanAnimationDuration = 2; // seconds

  // URLs y endpoints
  // Servidor API por defecto. Para probar contra otro API (ej. local):
  //   flutter run -d chrome --dart-define=API_URL=http://localhost:7000/api
  static const String defaultServerApi = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://192.168.0.32:8886/api',
  );
  static const String loginEndpoint = '/Account/Login';
  static const String productEndpoint = '/products';
  static const String priceEndpoint = '/v2/products'; // {codigo}/price

  static const String warehouseListEndpoint = '/Warehouse/list';
  static const int warehouseListTimeout = 10; // seconds

  // Servicio de impresión Zebra (Scanner Agent, una PC por tienda)
  static const int defaultPrintServicePort = 8100;
  static const String printZebraEndpoint = '/print/zebra';
  static const String printStatusEndpoint = '/status';
  static const int printServiceTimeout = 10; // seconds

  // Impresión en lote
  static const String prefsBatchLabels = 'batchLabels';
  static const String prefsBatchInputMode = 'batchInputMode'; // camera | reader
  static const int batchMaxFront = 25;
  static const int batchMaxCopies = 10;
  static const int batchZplChunkSize = 10; // productos por request al servicio
  static const int batchRescanCooldownMs = 1500; // lectura sostenida de cámara

  // Lector óptico sin sufijo Enter: se envía al terminar la ráfaga de teclas
  static const int readerIdleMs = 150; // silencio que marca fin de lectura
  static const int readerMaxMsPerChar = 50; // más lento = tecleo manual
  static const int readerMinLength = 4;

  // Configuraciones de la app
  static const String appName = 'Barcode Scanner';
  // NOTA: La versión se lee automáticamente de pubspec.yaml usando package_info_plus
  // No es necesario duplicarla aquí

  // Mensajes de error
  static const String errorIncorrectPassword = 'Contraseña incorrecta';
  static const String errorProductNotFound = 'Producto no encontrado';
  static const String errorNetworkConnection = 'Error de conexión';
  static const String errorUnknown = 'Error desconocido';

  // Mensajes de éxito
  static const String successConfigSaved =
      'Configuración guardada exitosamente';
  static const String successProductFound = 'Producto encontrado';

  // Configuraciones de impresión
  static const String printCompanyName = 'Mi Empresa';
  static const String printFooter = 'Gracias por su compra';
  static const String printerModel = 'TSC Alpha-3RB';
  static const String printerType = 'Térmica de etiquetas';

  // Configuraciones específicas de TSC
  static const double labelWidth = 58.0; // mm
  static const double labelHeight = 40.0; // mm
  static const double labelGap = 2.0; // mm

  //Configuraciones font size tool tips
  static const double titleFontSize = 16;
  static const double subtitleFontSize = 14;
}
