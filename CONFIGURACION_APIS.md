# Guía de Configuración de APIs - Ecochaak

## Google Sign-In Setup

### Paso 1: Google Cloud Console
1. Ve a https://console.cloud.google.com/
2. Crea un nuevo proyecto o selecciona uno existente
3. En el menú lateral, ve a "APIs y servicios" > "Biblioteca"
4. Busca y habilita "Google Sign-In API"

### Paso 2: Credenciales OAuth
1. Ve a "APIs y servicios" > "Credenciales"
2. Haz clic en "Crear credenciales" > "ID de cliente de OAuth"
3. Selecciona "Aplicación web" para web, o "Android" para móvil
4. Para Android:
   - Nombre del paquete: `com.example.ecochaak`
   - Huella digital SHA-1: (obtén con `keytool -list -v -keystore ~/.android/debug.keystore`)
5. Para Web:
   - URI de redireccionamiento: `https://ecochaak-1f9af.firebaseapp.com/__/auth/handler`

### Paso 3: Actualizar código
1. Copia el Client ID de Android y actualiza en `lib/registrarse.dart`:
   ```dart
   serverClientId: 'TU_CLIENT_ID_DE_ANDROID_AQUI',
   ```
2. Descarga el `google-services.json` actualizado y reemplaza el archivo en `android/app/`

## Facebook Login Setup

### Paso 1: Facebook Developers
1. Ve a https://developers.facebook.com/
2. Crea una nueva app o selecciona una existente
3. Agrega el producto "Facebook Login"

### Paso 2: Configuración de la app
1. En "Configuración" > "Básica", obtén:
   - App ID
   - Client Token
2. En "Facebook Login" > "Configuración":
   - URI de redireccionamiento OAuth válidas: `https://ecochaak-1f9af.firebaseapp.com/__/auth/handler`

### Paso 3: Actualizar Android
Actualiza `android/app/src/main/res/values/strings.xml`:
```xml
<string name="facebook_app_id">TU_APP_ID_AQUI</string>
<string name="facebook_client_token">TU_CLIENT_TOKEN_AQUI</string>
```

## Firebase Configuration
Asegúrate de que en Firebase Console:
1. Authentication > Sign-in method: Habilita Google y Facebook
2. Para Facebook: Agrega App ID y App Secret de Facebook

## Verificación
Después de configurar todo:
1. Ejecuta `flutter clean`
2. Ejecuta `flutter pub get`
3. Prueba el login en la app