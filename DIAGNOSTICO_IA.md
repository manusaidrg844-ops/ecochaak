# 🔍 Guía de Diagnóstico - Escaneo con IA

## Problemas Solucionados ✅

### 1. **Permisos de Cámara**
- ✅ Agregados permisos en `AndroidManifest.xml`:
  - `CAMERA`
  - `WRITE_EXTERNAL_STORAGE`
  - `READ_EXTERNAL_STORAGE`
  - `INTERNET`

- ✅ Agregadas descripciones en `Info.plist` (iOS):
  - `NSCameraUsageDescription`
  - `NSPhotoLibraryUsageDescription`
  - `NSPhotoLibraryAddOnlyUsageDescription`

### 2. **API Key Segura**
- ✅ Creado archivo `lib/config/api_config.dart` 
- ✅ La API key está centralizada (aunque aún en el código)
- ⚠️ **URGENTE**: Mover a Firebase Remote Config o Backend

### 3. **Manejo de Errores Mejorado**
- ✅ Logs detallados con `debugPrint()`
- ✅ Mensajes de error específicos por tipo
- ✅ Detección de problemas: API Key, Permisos, Cuota, Tamaño de imagen

---

## Pasos para Verificar la Conexión

### Paso 1: Verificar Permisos en el Dispositivo
```
1. Abre la app
2. Ve a Configuración > Ecochaak > Permisos
3. Verifica que "Cámara" esté permitida
```

### Paso 2: Revisar Logs en Consola
```
Abre VS Code Terminal y ejecuta:
flutter run -d chrome --web-port 54631

Busca mensajes que empiezan con [IA SCAN]
```

### Paso 3: Validar API Key
La API key en `lib/config/api_config.dart` debe ser válida.

**Problemas comunes:**
- API Key deshabilitada en Google Cloud Console
- Cuota de uso excedida
- IP bloqueada por Google
- Clave fue comprometida (visible en repositorio público)

---

## Recomendaciones de Seguridad 🔒

### CRÍTICO: Proteger API Key
La API key está expuesta en el código. Debe mover a:

**Opción 1: Firebase Remote Config (Recomendado)**
```dart
final remoteConfig = FirebaseRemoteConfig.instance;
final apiKey = remoteConfig.getString('gemini_api_key');
```

**Opción 2: Backend Seguro**
```dart
// Llamar a tu servidor backend
final response = await http.post(
  Uri.parse('https://tu-backend.com/analyze'),
  body: {'image': base64Image}
);
```

**Opción 3: Cloud Functions**
```dart
// Usar Firebase Cloud Functions como proxy
final callable = FirebaseFunctions.instance.httpsCallable('analyzeImage');
```

---

## Checklist de Debugging

- [ ] Permisos de cámara concedidos en el dispositivo
- [ ] API Key válida en `lib/config/api_config.dart`
- [ ] Conexión a Internet activa
- [ ] Ver logs: `flutter run -d <device> -v` para verbose
- [ ] Reiniciar app después de cambios
- [ ] Probar con una imagen clara del residuo
- [ ] Verificar cuota de Gemini API en Google Cloud Console

---

## Próximos Pasos Recomendados

1. **Aumentar Seguridad**: Mover API key a Remote Config
2. **Agregar Retry Logic**: Si falla, reintentar hasta 3 veces
3. **Caché Local**: Guardar análisis previos para evitar llamadas repetidas
4. **Analytics**: Trackear errores para ver patrones
5. **Rate Limiting**: Limitar escaneos por usuario para no exceder cuota

---

## Scripts Útiles para Debuggin

```dart
// Verificar conectividad
import 'package:connectivity_plus/connectivity_plus.dart';

Future<bool> checkConnectivity() async {
  final connectivity = Connectivity();
  final result = await connectivity.checkConnectivity();
  return result.contains(ConnectivityResult.mobile) || 
         result.contains(ConnectivityResult.wifi);
}

// Ver cuota de API
// Abre: https://console.cloud.google.com/apis/api/generativelanguage.googleapis.com/quotas
```

---

## Contacto de Soporte
Si aún hay errores:
1. Mira los logs detallados (`debugPrint`)
2. Verifica el error específico en Google Cloud Console
3. Valida que la API Key tenga permisos en el proyecto correcto
