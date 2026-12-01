# CEREBRO_PROYECTO — App Flutter ChapaTuRepuesto

Contexto compacto para un agente de código. Léelo antes de tocar nada. El
backend vive en `../Chapaturepuesto_BACKEND` (tiene su propio
CEREBRO_PROYECTO.md con endpoints y reglas de negocio).

## Qué es

App del marketplace de repuestos de moto. **Android y web** con el mismo
código (iOS solo si el dueño lo pide). Flutter 3.47 / Dart 3.13, Material 3,
sin gestor de estado: `AppScope` (InheritedWidget) reparte repositorios y dos
`ChangeNotifier` (`Session`, `CartStore`); dos `ValueNotifier` globales en
`main.dart` (`themeMode`, `shopMode`).

## Cómo correr / probar

- `flutter run --dart-define=API_BASE_URL=http://<IP_PC>:9000` (emulador
  `10.0.2.2`; web `-d chrome --web-port=5000` con `http://localhost:9000`).
  Opcional `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
- `flutter analyze` (debe quedar limpio) · `flutter test` (19 unitarios sin
  red) · E2E contra backend real: `flutter test test/live_admin_test.dart
  --dart-define=API_BASE_URL=http://localhost:9001 --dart-define=LIVE=true`
  (login admin, comprador completo, proveedor edita tienda, campana).
- `flutter build web` / `flutter build apk --debug` compilan.
- Guía funcional detallada: `GUIA_INTEGRACIONES_APP.md`.

## Estructura (`lib/`, 45 archivos)

| Ruta | Qué hay |
|---|---|
| `main.dart` | `ChapaTuRepuestoApp` (instancia repos + AppScope), `_Root` (splash / login / `AdminShell` / `SupplierShell` / `BuyerShell`; proveedor con `shopMode` = `BuyerShell(asSupplier: true)`), rutas con `onGenerateRoute`, `BuyerShell` (Buscar · Tiendas · Carrito · Pedidos) |
| `core/app_scope.dart` | DI: `api`, `session`, `auth`, `catalog`, `orders`, `suppliers`, `admin`, `cart` |
| `core/network/api_client.dart` | `dio` con Bearer y 401→logout; `ApiException` con `detail` del backend; **`stripNulls`** (los null no viajan en el body: el backend tiene defaults y un null da 422); `uploadImage(XFile, folder)` por bytes; `asDouble` (números que llegan como texto) |
| `core/network/api_config.dart` | `API_BASE_URL`, `GOOGLE_SERVER_CLIENT_ID`, `imageUrl(path)` para rutas relativas `/uploads/...` |
| `core/app_theme.dart` | Azul `#1A365D` + naranja del logo `#F4731A` (`kBrandAmber`); superficies suaves, inputs/cards con borde, NavigationBar con indicador naranja. **`FilledButton` tiene ancho infinito por tema**: dentro de `Row`/`Wrap`/`trailing` usar `OutlinedButton`/`TextButton` o envolver en `Expanded` |
| `core/format.dart` | `soles()`, `parseServerDate` (backend manda UTC sin zona), `shortDate/dateTimeLabel/timeLabel/dayLabel/sameDay`, **`categoryLabels` mapa global mutable** (lo llena `CatalogRepository.loadCategories()` vía `Session.refreshMotos`; `createCategory` lo actualiza), `categoryLabel/knownCategories` |
| `shared/widgets/app_widgets.dart` | `AsyncView` (loading/error/vacío con `refreshKey`), `PartImage`, `StockChip`, `SectionTitle`, `BrandTitle` (isotipo + título en AppBars), `BrandLogo` (login/splash), `showError/showInfo` |
| `assets/` | `ctr_logo.png` (logo completo, fondo transparente), `ctr_mark.png` (isotipo), `ctr_icon.png` (launcher; `dart run flutter_launcher_icons` regenera Android + web) |
| `shared/widgets/map_picker_page.dart` | `MapPickerPage` (elegir lat/lng tocando OSM) y `StoreMap` (mapa fijo). `flutter_map`, sin API key |
| `features/auth` | `User`/`UserRole`/`UserMoto`, `AuthRepository` (login form-urlencoded, register, google, forgot/reset, perfil, motos, notificaciones, feedback), `Session` (token en secure storage, `motos` cacheadas, `googleReady`, `signOut` notifica primero), `LoginPage` (Google: `authenticate()` Android / `attemptLightweightAuthentication()` web), `ForgotPasswordPage` |
| `features/catalog` | `Product/ProductPage(parsed)`, `Store/StoreReview` (**`ownerEmail` opcional, solo en contexto admin**), `Compatibility`; `CatalogRepository` (+alertas); `SearchView` (`CompatibilityFilters` **ocultos por defecto** detrás de botón "Mostrar filtros"; `Offstage` mantiene el widget vivo para que `_filtersKey.currentState?.select()` siga funcionando en los chips de "Mis motos"), `ProductDetailPage`, `StorePage`/`StoresView` |
| `features/cart` | `CartStore` persistido, agrupado por tienda; `CartView`, `CheckoutPage` |
| `features/orders` | `Order` (events, buyer, messageCount, canReviewBuyer), `ChatMessage` (con `imageUrl` y `channel`), `DirectChatMessage`; `OrderRepository` (checkout, list `asBuyer`, `yapeInfo()`, pay manual, `receiptPdfUrl`, messages con canal, reviewBuyer); `OrdersView`, `OrderTrackingPage` (stepper con fechas, pagar → muestra QR Yape + nº teléfono + código pedido para copiar, PDF, chat, calificar), `ChatPage` (polling 4 s `after_id`, **canales admin/supplier** con switcher, envío de imágenes, chip de fecha, hora en burbuja), `ReceiptPage` |
| `features/supplier` | `SupplierRepository`; `SupplierShell` (Tienda con KPIs/cobro/verificación + **"Ver mi perfil público"** (reusa `StorePage`: mapa, calificaciones, comentarios) · Pedidos · Repuestos **agrupados por categoría (`ExpansionTile`, alfabético dentro)**; botón "Comprar" → modo comprador), `StoreFormPage` (logo, mapa, lat/lng), `ProductFormPage` (galería hasta 5 fotos con `pickMultiImage`, tocar miniatura = portada; botón "+" crea categoría; compatibilidades; **al editar se carga el producto completo** para no perder compatibilidades), `PaymentConfigPage` |
| `features/profile` | `ProfilePage` (avatar, editar datos, mis motos, alertas, modo comprador, tema, sugerencia, **libro de reclamaciones**, **acerca de / T&C**, salir), `MyMotosPage`, `AlertsPage`, `NotificationsPage`, **`LegalPage`** (4 tabs: Acerca de + Contacto · Términos y Condiciones · Política de Devoluciones · Libro de Reclamaciones form INDECOPI). `LegalPage.route = '/legal'`; recibe `arguments: String?` ('about'/'terms'/'returns'/'complaints'). Formulario reclamaciones: prefill desde sesión activa, envía a `POST /reclamaciones`, muestra correlativo CTR-R-NNNN como constancia. Accesible sin login desde el pie de página de `LoginPage`. |
| `features/admin` | `AdminRepository` (+`reclamaciones()`, `responderReclamacion()`, `movements()`, `registrations()`, `directConversations()`, `directMessages()`, `sendDirectMessage()`), `AdminShell` (Resumen · Usuarios · Tiendas · Pedidos · **Movimientos** · **Registros** · **Chat** · Ideas · **Reclamos**). Movimientos: filtros fecha (hoy/semana/mes/año/rango) + email + gráfica barras. Registros: filtros fecha/rol + conteo pedidos + gráfica. Chat directo: lista conversaciones → chat con proveedor + imágenes. Tiendas: subtitle muestra `ownerEmail`. Chips de rol: `onSelected: (v) => _role = v ? r : null`. **Reclamos tab**: lista con filtro pendientes, diálogo para responder. |

## Contrato con el backend (lo que la app asume)

- Errores: `{"detail": "texto en español"}` → se muestra tal cual en SnackBar.
- `next_status` del pedido ya viene filtrado por rol: los botones salen de ahí.
- Imágenes: rutas relativas `/uploads/<folder>/x.jpg`; la app antepone base URL.
- Pagos: Yape QR del admin (`/payments/yape-info` → `{phone, qr_image}`) → se muestra QR + nº teléfono + código pedido; comprador envía captura por chat canal admin; admin marca `payment_verified`. MP/Niubiz eliminados.
- Registrations: `GET /admin/registrations` devuelve `{total, daily, items}` donde cada item incluye `last_login_at` y `product_count`. PDF: `GET /admin/registrations.pdf?token=JWT`.
- DMs: `GET/POST /supplier/direct-messages` (lado proveedor), `GET /admin/direct-conversations` + `GET/POST /admin/direct-messages/{user_id}` (lado admin).
- Token JWT: `ApiClient.token` (campo público `String?`). `ApiConfig.baseUrl` es static const. Para abrir URLs en browser con auth, pasar token como query param.

## Dependencias (todas sirven en Android y web)

`dio`, `flutter_secure_storage`, `image_picker`, `speech_to_text`,
`google_sign_in` 7, `url_launcher`, `flutter_map` + `latlong2`. No hay
Firebase (push por polling/correo hasta que exista proyecto FCM).

## Convenciones para el agente

- No leer `AppScope`/`ScaffoldMessenger` en `initState` (usar `Future.microtask`).
- Parchear con scripts Python; `dart format` cambia indentación de algunos
  archivos (domain/), comprobar antes de buscar texto.
- Tras cambios de UI: `flutter analyze`, `flutter test`, y si toca flujo,
  el E2E `LIVE=true` contra el backend con seed.

## Bitácora de indicaciones del dueño (cronológica)

- 2026-09-14 · MVP completo con vistas por rol (admin / proveedor con modo
  comprador / comprador); Google, recuperación, panel proveedor, voz, ofertas,
  carrito, pagos, PDF, seguimiento, calificación; guías de integración.
- 2026-09-14 · Fixes: admin crasheaba (FilledButton en trailing), `Decimal`
  como texto, logout web colgado, PDF/foto/Google en web, subida de imágenes
  (mount capturaba el POST), voz tipo YouTube con chips "Entendí".
- 2026-09-14 · Mis motos, chat por pedido, alertas, reputación en dos vías.
- 2026-09-14 · Foto de perfil y logo; edición de perfil/tienda (422 por
  nulls); mapa OSM interactivo; CRUD revisado.
- 2026-09-15 · Toasts descriptivos (no borrar producto en compra); campana de
  notificaciones junto al icono de usuario con recargar; chat con fecha una
  vez por día y hora en burbuja; aviso por cambio de nombre de producto.
- 2026-09-15 · Mantener este archivo actualizado con cada indicación nueva.
- 2026-09-15 · En la raíz `D:\ChapaTuRepuesto` (fuera de los repos): `INSTALACION.md`
  (manual desde cero: versiones, Docker, venv, ctr, Flutter, workspace VS Code)
  y `Sugerencias-A-IMPLEMENTAR.md` (ideas priorizadas A–F).
- 2026-09-15 · `CONTEXTO-ACTUAL-PROYECTO.md` en la raíz: explicación completa del
  proyecto para el equipo (roles, BD, flujo de pedido, imágenes, voz,
  notificaciones, pruebas). Actualizarlo cuando cambie algo de fondo.
- 2026-09-20 · Perfil público de la tienda desde su panel; hasta 5 fotos por
  producto; categorías dinámicas (admin y tiendas; "Accesorios"); repuestos del
  proveedor agrupados por categoría y alfabéticos; "Ver más" sin reiniciar la
  grilla; tema con colores del logo `CTR_LOGO.png` (assets + launcher icons).
  Google: client ID web ya en `.vscode/launch.json` (Cristian) y en `.env` del
  backend. FCM: no existe (sin Firebase).
- 2026-09-20 · Login con logo de fondo blanco (`ctr_logo_white.png`); tarjetas
  del resumen admin compactas (grilla de alto fijo). `INSTALACION.md §4`: cómo
  activar Google (SHA-1 por compañero, puerto 5000) y el correo de Lucía.
- 2026-09-20 · Google en web: boton oficial `renderButton` (popup) via
  `auth/presentation/google/` (import condicional web/stub) + stream
  `authenticationEvents`; web solo `clientId`, Android solo `serverClientId`.
  El client ID viaja en `GET /health` (`google_client_id`): la app ya no
  necesita `--dart-define` para Google.
- 2026-09-22 · Buscador por voz: la palabra de categoría ahora **filtra**
  (antes solo sumaba puntos, "muéstrame accesorios" daba 0), acepta singular
  y plural (electrico/electricos) y se ignoran verbos de relleno
  (tienes/hay/cuesta/cuánto…). Ejemplos probados en el README del backend.
- 2026-09-22 · Dictado en web arreglado: `pauseFor` (3 s) cortaba la escucha
  porque la Web Speech API no emite nivel de sonido; ahora `pauseFor` solo en
  Android, idioma forzado `es-PE` y `onError`/`onStatus` conectados
  (`speechErrorText`). Recordar: en web el micro exige localhost/https.
- 2026-09-22 · Marca del repuesto visible junto al código en tarjetas del
  buscador, carrito, pedido y constancia (`brandAndCode`); `order_items.brand`
  congela la marca al comprar (**requiere `ctr reset`**). Brave bloquea el
  dictado: aviso a los 8 s sin audio + texto explicando cómo activarlo.
- 2026-09-22 · El backend ya migra columnas solo; correo de pedido limitado a
  pagado/entregado/cancelado (la campana sigue recibiendo todo).
- 2026-09-22 · Tres tipos de moto en toda la app: filtro de tipo en el buscador,
  selector en el diálogo de compatibilidad del proveedor, tipo en "Mis motos" y
  en los chips de la ficha (`motoTypeLabels/motoTypeIcons` en format.dart).
  Perfil del comprador: dirección guardada con selector de mapa; checkout deja
  elegir esa o una nueva para el pedido, ambas con punto en el mapa.
- 2026-09-17 · `PENDIENTE.md` en la raíz: checklist de servicios/credenciales que
  faltan (Google, SMTP, MP, Niubiz, dominio, keystore, legales, FCM, Yape vía
  pasarela, RUC API, mapas, Sentry, SUNAT) con cómo conseguir cada clave.
- 2026-09-25 · Merge de CRISTIAN (FCM): firebase_core/firebase_messaging/
  flutter_local_notifications, `google-services.json`, plugin gms 4.5.0 y
  `lib/core/notifications/firebase_notifications.dart` (canal
  `chapaturepuesto_notifications`). `Session.registerFcmToken()` sube el token a
  `PUT /auth/me/device` al entrar y al restaurar sesión. **Arreglado:** su
  `main()` llamaba `Firebase.initializeApp()` sin opciones y en web reventaba
  antes de `runApp` (pantalla en blanco, "Null check operator used on a null
  value"); ahora va dentro de `if (!kIsWeb) { try { ... } }`, así que web
  arranca y Android sobrevive sin `google-services.json`. Push = solo Android;
  en web la campana cubre lo mismo. Ojo: `flutter build web` compila igual con
  ese bug, hay que **abrir** la web para detectarlo. Guía en la raíz:
  `VERIFICAR-CAMBIOS-CRISTIAN.md`.
- 2026-09-25 · **Pestaña "Estadísticas" en el panel de la tienda**
  (`stats_page.dart`): KPIs, barras de venta y de pedidos por día, rankings de
  repuestos / categorías / clientes, dona de estados y aviso de stock bajo.
  Gráficas propias en `shared/widgets/charts.dart` (`DailyBars`, `RankingBars`,
  `DonutChart`, `StatTile`) — widgets + un CustomPainter, **sin sumar fl_chart**.
  Test con la respuesta REAL del backend en celular y escritorio
  (`supplier_stats_test.dart`); encontró dos desbordes que ya están corregidos.
- 2026-09-25 · **design.md aplicado** (`/ui-ux-pro-max:brand`): `app_theme.dart`
  usa los tokens exactos (claro #F8FAFC/#FFFFFF/#0F172A/#64748B/#E2E8F0, oscuro
  #0B1120/#1E293B/#F8FAFC/#94A3B8/#334155), naranja #F4731A como color de
  interacción, botones radio 10, inputs con relleno #F1F5F9 y foco naranja 2px,
  cards planas con borde y sombra 0.05. Nuevo `AdaptiveScaffold`: NavigationBar
  en móvil y **NavigationRail azul** desde 600 px (extendido desde 900) en las
  tres pantallas raíz. `FormBox` limita los formularios a 600 px en escritorio.
  `BrandLoader` (isotipo girando) reemplaza al CircularProgressIndicator y el
  estado vacío lleva un engranaje naranja.
- 2026-09-25 · `GUIA_WEB_CEL.md` en la raíz: cómo correr Chrome y el celular a
  la vez. **`flutter run -d all` NO sirve** (ignora web y escritorio, probado):
  son dos terminales. Alternativa de una sola terminal:
  `-d web-server --web-hostname 0.0.0.0`, pero por IP el navegador no da
  micrófono ni GPS. Ojo: la IP de la PC cambió de 192.168.1.18 a 192.168.1.92.
- 2026-09-25 · **Bug en Android al dictar** (pantalla roja
  `navigator.dart:5949 '!_debugLocked'`, que es el assert de
  `NavigatorState.build`): la hoja de dictado tenía TRES salidas —botón
  "Usar lo dictado", `onResult` final y el estado `done`/`notListening`— y en
  Android llegan casi juntas, así que se hacía un segundo `Navigator.pop`
  sobre la ruta que ya se estaba cerrando y el Navigator se reconstruía
  bloqueado. Arreglo: un único `_close(heard)` con cerrojo `_closed` en
  `voice_search_bar.dart`. De paso, la hoja ahora va en
  `SingleChildScrollView` (con el aviso de error se desbordaba 19 px y tapaba
  los botones). Test `voice_search_test.dart`: simula la carrera por el canal
  `plugin.csdcorp.com/speech_to_text` con el buscador en una ruta empujada;
  **verificado que falla si se quita el cerrojo**.
- 2026-09-28 · `DESPLIEGUE.md` en la raíz: guía para producción. Flutter web
  build con `--dart-define=API_BASE_URL=<URL-Railway>` → Netlify.
  GitHub Actions en `.github/workflows/deploy_web.yml` auto-despliega al hacer
  push a main (secrets: API_BASE_URL, NETLIFY_AUTH_TOKEN, NETLIFY_SITE_ID).
  APK build local con mismo dart-define → GitHub Releases o Firebase App
  Distribution. Keystore en `android/chapaturepuesto.jks` + `key.properties`.
- 2026-10-22 · **Filtros de compatibilidad ocultos por defecto**: `CompatibilityFilters` en `SearchView` ahora vive dentro de `Offstage(offstage: !_showFilters)` — toggled con botón "Mostrar / Ocultar filtros". `Offstage` mantiene el widget (y `_filtersKey`) en el árbol para que los chips de "Mis motos" (`_filtersKey.currentState?.select(...)`) sigan funcionando aunque los filtros estén ocultos.
- 2026-10-22 · **Fix admin usuarios**: chips de rol ahora usan `onSelected: (v) => _role = v ? r : null` — tocar el chip activo vuelve a "Todos" (antes quedaba bloqueado en ese rol). Tab Tiendas: subtitle muestra el email del propietario (`Store.ownerEmail` parseado de `json['owner']['email']`); el backend ya devolvía ese campo pero `Store.fromJson` no lo leía.
- 2026-10-22 · **LegalPage** (`lib/features/profile/presentation/legal_page.dart`): pantalla de 4 tabs accesible sin login (pie de `LoginPage`) y con login (perfil). Contiene: Acerca de / Contacto (+51 992712408, luisbarboza0503@gmail.com, Calle Nueva York 198 Chiclayo), T&C (11 artículos, Ley 29571/29733), Política de Devoluciones (7 días hábiles Art. 29), Libro de Reclamaciones (form INDECOPI completo, correlativo CTR-R-NNNN). Prefill nombre/correo/teléfono/dirección si hay sesión. Sin dependencias externas.
- 2026-10-22 · **Panel admin — tab Reclamos**: nuevo 6º tab que lista reclamaciones INDECOPI desde `GET /admin/reclamaciones`. Filtro "Solo pendientes". Toca una → diálogo para escribir respuesta y marcar resuelta (`PATCH /admin/reclamaciones/{id}`).
- 2026-10-22 · **`netlify.toml`** en raíz del repo app: `publish = "build/web"` + redirect `/* → /index.html (200)` para que las rutas de Flutter web funcionen al recargar o acceder directo a una URL. HTTPS es automático en Netlify — activar "Force HTTPS" en Site Settings → Domain Management → HTTPS.
- 2026-10-27 · **Tema claro por defecto**: `themeMode` en `main.dart` inicializa con `ThemeMode.light` (antes `ThemeMode.system`). El toggle "Tema oscuro" en `ProfilePage` ya existía; solo cambia el valor inicial.
- 2026-10-27 · **Estado "Pago por verificar"**: `orderStatusLabel('payment_verified')` en `order.dart` cambiado de 'Pago verificado' → 'Pago por verificar'. Sincronizado con el backend.
- 2026-10-27 · **Ordenación catálogo (backend)**: productos con stock y foto aparecen primero; luego orden alfabético por nombre.
- 2026-10-22 · **APK v1.2.0** generado y publicado en GitHub Releases. Build: `flutter build apk --release --dart-define=API_BASE_URL=https://chapaturepuestobackend-production.up.railway.app --dart-define=GOOGLE_SERVER_CLIENT_ID=517447522240-t5vs374u6tk3rimrufkpnomu3974h7gs.apps.googleusercontent.com`. Repo de la app hecho **público** (no había secretos hardcodeados; GitHub Secret Scanning activo). Descarga directa desde `LoginPage` web funciona sin auth.
- 2026-10-18 · **Overflows corregidos**:
  `stats_page.dart` `_Kpis` grid: `childAspectRatio: 1.6` → `mainAxisExtent: 124`
  (altura fija; en móviles ~320 dp y/o textScaleFactor ≥1.15 el tile de
  Calificación se desbordaba 4 px).
  `admin_shell.dart` `_StatGrid`: `mainAxisExtent: 64` → `mainAxisExtent: 76`
  (a textScaleFactor ~1.33 «Android Large» el contenido titleSmall+labelSmall
  necesitaba ~48 dp y solo había 44; 76 da 56 dp de espacio, aguanta hasta ×1.5).
- 2026-10-18 · **`rollo.md`** en raíz: documento de ventas que traduce cada
  feature técnico a beneficio concreto para comprador y proveedor.
- 2026-10-27 · **BuyerType en User**: enum `BuyerType` (normal 3%, taller 5%) en `user.dart`; `User.buyerType` campo parseado de `json['buyer_type']`. `AuthRepository.register()` acepta `BuyerType? buyerType`. `LoginPage`: nuevo `SegmentedButton<BuyerType>` visible cuando `_registering && _role == UserRole.buyer` para elegir tipo de comprador. `Order.platformFee`/`platformFeeRate` parseados del backend.
- 2026-10-27 · **Checkout con comisión**: `CheckoutPage` muestra fila "Comisión de plataforma (X%)" y "Total estimado" = `cart.total + cart.subtotal * buyerType.rate`. Mensaje explicativo debajo. Botón muestra `~S/ estimado`. La comisión real la calcula el backend al crear el pedido.
- 2026-10-27 · **Suscripción en tiendas**: `Store.subscriptionActive`/`subscriptionDaysLeft` parseados del backend. `SupplierShell._StoreTab` muestra banner rojo si `!subscriptionActive`. `AdminRepository.extendSubscription(id)`. `AdminShell._StoresTab`: subtitle incluye estado de suscripción, botón "+30 días" junto a "Verificar".
- 2026-10-27 · **T&C actualizados** (`LegalPage`): Art. 6 ahora describe la comisión 3%/5% por tipo de comprador. Art. 12 nuevo: suscripción mensual S/ 100 para proveedores.
- 2026-10-27 · **Web idle timeout** (`main.dart`): `_WebIdleRoot` widget — si `kIsWeb`, `Listener` (onPointerDown/onPointerMove) + `Timer(30 min)` → `session.signOut()`. En mobile: transparente (solo retorna `_Root` sin listener).
- 2026-09-25 · **Mensaje duplicado en el chat del pedido** (solo lo veía quien
  escribía): el refresco de 4 s sale con el `after_id` de antes; si respondía
  después del envío, traía de vuelta el mensaje que `_send` ya había agregado.
  Arreglo en `chat_page.dart`: un único `_merge(news)` **deduplicado por id**
  por el que pasan el envío, el poll y el botón de recargar (también cubre dos
  refrescos solapados). Test `chat_page_test.dart`, verificado en los dos
  sentidos: sin el dedupe salen 2 burbujas, con él 1.
- 2026-11-21 · **Pago Yape QR (reemplaza MP/Niubiz)**: `order_tracking_page.dart` muestra QR de Yape + instrucciones al comprador cuando `status == payment_verified && !isAdmin`. Admin ve botón "Verificar pago" en lugar de "Pagar". QR e instrucciones en el chat admin del pedido.
- 2026-11-21 · **Chat directo proveedor↔admin**: nuevo 5º tab "Chat con Admin" en `SupplierShell` con polling 4s, dedup por id, envío de imágenes. Repositorio: `directMessages()` y `sendDirectMessage()` en `supplier_repository.dart`. Modelo `DirectChatMessage` en `order.dart`.
- 2026-11-21 · **PDF export de registros**: botón "PDF" en `_RegistrationsTab` del admin, abre URL del backend con JWT como query param → descarga PDF landscape con fpdf.
- 2026-11-21 · **Action tracking UI**: `_RegistrationsTab` muestra `last_login_at` y `product_count` por proveedor en cada registro.
- 2026-11-22 · **Fix `_exportPdf`**: usaba `AppScope.of(context).api.baseUrl` (no existe) y `AppScope.sessionOf(context).token` (no existe). Corregido a `ApiConfig.baseUrl` (static const) y `AppScope.of(context).api.token` (campo público de `ApiClient`).
- 2026-11-22 · **Fix string interpolation en `_RegistrationsTab`**: comillas anidadas en ternarios dentro de `${}` rompían el string literal. Extraído a variables `prodTxt`/`loginTxt` con `Builder` widget.
- 2026-11-22 · **Version bump a 1.7.1+13** (`pubspec.yaml`). APK v1.7.1 (58.5 MB) subido a GitHub Releases: `https://github.com/LUXOdi7/chapa_tu_repuesto_app/releases/tag/v1.7.1`. Release notes: chat proveedor↔admin, PDF export, tracking, fix syntax registros.
- 2026-11-22 · **Deploy confirmado**: Netlify auto-deploy OK (GitHub Actions, 3 builds exitosos). Backend Railway auto-deploy OK. Test E2E 19/19 PASS contra producción (script `D:\ChapaTuRepuesto\test_flow.py`).
- 2026-11-22 · **flutter analyze limpio**: 0 errors, 0 warnings, solo 10 info-level (unnecessary_underscores y use_build_context_synchronously pre-existentes, no de los cambios nuevos).
- 2026-11-22 · **Pendiente**: auditoría completa del sistema (lógica, errores, código muerto, seguridad) + generación de manual de usuario desde 3 POVs (comprador, proveedor, admin). El dueño lo pidió en esta sesión.
- 2026-11-22 · **v1.8.0+14 — Mejoras batch**: placeholder búsqueda rotativo (5 ejemplos); botón WhatsApp en detalle producto; delivery default = recojo en tienda + nota chat; `payment_rejected` state (banner, icon, color, action, canPay retry); referidos (código en registro + share WhatsApp en perfil); comparador de precios renombrado con resumen precio mínimo; detalles de pago (fecha, comisión) en tracking; dashboard público (tiendas, productos, ventas, marcas) como banner en búsqueda; mapa de tiendas toggle en pestaña Tiendas (FlutterMap markers); guía FCM paso a paso en GUIA_FCM_PUSH.md.
- 2026-11-22 · **Backend fixes post-E2E**: (1) `ORDER_FLOW` no permitía `payment_verified → payment_rejected` (admin no podía rechazar pago verificado). (2) MySQL ENUM en columnas `orders.status` y `order_events.status` no incluía `payment_rejected` → 500 al escribir. Fix: `_sync_enum_columns()` en `db.py` hace ALTER MODIFY al arrancar. E2E final: **27/27 PASS** contra producción (referidos, payment_rejected + re-pago, public stats, notificaciones, PDFs, cleanup).
- 2026-11-22 · **Fix búsqueda gris en web (root cause)**: `voice_search_bar.dart` declaraba `const _hints = [...]` (lista inmutable) y luego `late final _hint = (_hints..shuffle()).first`. `.shuffle()` en una lista `const` lanza `UnsupportedError`. En release mode (Netlify/APK) Flutter renderiza un **recuadro gris** silencioso en vez de la pantalla roja de debug → toda la `SearchView` desaparecía. Fix: `const` → `final`. Otros fixes incluidos en v1.8.2: eliminado banner publicStats, eliminado mapa de tiendas (FlutterMap), deshabilitado service worker (`--pwa-strategy=none`), removido Firebase JS SDK de `index.html`. APK v1.8.2 en GitHub Releases.
- 2026-11-23 · **Batch admin + proveedor + catálogo (v1.8.2+18)**:
  - **Users tab: verificar/quitar tienda**: `User.storeVerified` campo nuevo parseado de `json['store_verified']`. En `_UsersTab._edit()`, opción "Verificar tienda" / "Quitar verificación" para proveedores con tienda. Badge VERIFICADO/NO VERIFICADO en subtitle.
  - **Orders tab: PDF export**: botón "PDF" abre `GET /admin/orders.pdf?token=JWT` en browser externo.
  - **Movimientos: capturas de pago**: thumbnails 40×40 de `payment_images` en cada ListTile, con badge de cantidad; tap abre PageView fullscreen con InteractiveViewer.
  - **Dark mode fix**: `order_tracking_page.dart` contenedor código Yape → `scheme.secondaryContainer`/`scheme.onSecondaryContainer` (antes `Color(0xFFFFF8E1)` hardcoded, invisible en dark mode).
  - **Proveedor: pago suscripción Yape**: `_showSubscriptionPayment()` en `supplier_shell.dart` — diálogo con QR admin + teléfono + código referencia `SUB-{tienda}` + botón copiar. Import `YapeInfo` de `order_repository.dart`.
  - **Catálogo oculta tiendas no verificadas** (backend): productos de tiendas con `verified=False` ya no aparecen en búsquedas ni catálogo.
  - **Admin notificaciones** (backend): todos los admins reciben notificación campana en cambios de pedido, nuevas tiendas, y feedback.
  - **13 cuentas de prueba eliminadas** de producción vía `DELETE /admin/users/{id}`.
  - APK v1.8.2+18 subido a GitHub Releases.
- 2026-11-24 · **Redes sociales en la app**: iconos de Instagram, Facebook y TikTok (`@chapaturepuesto`) en `_AboutTab` de `legal_page.dart` (sección "Síguenos") y en footer de `login_page.dart`. Usan `url_launcher` con `LaunchMode.externalApplication`.
- 2026-11-24 · **Programa de referidos con incentivos (frontend)**: `User.referralCredits` (int) parseado del backend. En `profile_page.dart`: muestra créditos junto al código de referido + mensaje WhatsApp mejorado ("primera compra sin comisión"). En `checkout_page.dart`: calcula descuento de referido (1% por crédito, resta de la comisión base) y muestra texto verde "Descuento por referido: -X%". Backend calcula la comisión real.

- **2026-11-29** — Panel admin **Suscripciones**: tabla `subscription_payments`; `PATCH /admin/stores/{id}/subscription` acepta `{amount=100, extend=true}`, registra el pago y adjunta la última captura que la tienda envió por chat directo; `GET /admin/subscriptions` lista pagos + total. En la app: pestaña "Suscrip." y botón "Pago suscr." en Tiendas (con "Extender 30 días" opcional, para registrar pagos ya extendidos).

- 2026-11-29 · **APK v1.11.0+21** en GitHub Releases: https://github.com/LUXOdi7/chapa_tu_repuesto_app/releases/tag/v1.11.0 (panel Suscripciones, admin@ctr.pe).
- 2026-11-29 · **v1.10.0 — Perfil comprador + movimientos + pickup labels**:
  - **BuyerProfilePage** (`/buyer-profile`): muestra avatar, nombre, tipo, rating, teléfono, fecha registro. Accesible desde Order Tracking (InkWell + icono ↗ en nombre del comprador). Fix: `settings:` pasado a `MaterialPageRoute` para que `arguments` lleguen.
  - **Pickup labels**: `orderStatusLabel`/`orderActionLabel` aceptan `isPickup:` — 'shipped' → 'Listo para recoger en tienda', 'delivered' → 'Recogido en tienda'. `Order.isPickup` y `Order.buyerId` parseados del backend.
  - **Carrito se limpia tras checkout**: `scope.cart.clear()` en `checkout_page.dart`.
  - **NotificationBell en AdminShell**: campana de notificaciones en AppBar del panel admin.
  - **Movimientos tab fix**: backend cambiado de `paid_at != None` a `status == closed`.
- 2026-11-30 · **v1.10.0 — Batch UI features**:
  - **Reviews en StorePage**: filtro por estrellas (chips 1-5★ + "Todas"), mostrar más/menos (3 iniciales, botón expandir). Widget `_ReviewSection` stateful.
  - **Preview imagen en chat**: al seleccionar imagen aparece barra preview con miniatura (`Image.memory`), botón cancelar (✕) y enviar (✈). `_pendingImage`/`_pendingBytes` state.
  - **Deuda por proveedor en movimientos admin**: sección "Deuda por proveedor" con ListTile por tienda (pedidos, total, comisión, "A pagar" = total - comisión). Datos de `suppliers[]` del backend.
- 2026-11-30 · **Galería capturas con navegación**: `_showPaymentImages` ahora es `_ImageGalleryDialog` stateful con `PageController`, flechas prev/next, indicador "1/N" y botón cerrar.
- 2026-11-30 · **Ideas → Reportes**: tab renombrado a "Reportes" (icono `analytics`). Contiene ranking de proveedores por ventas (gráfica barras + lista numerada con pedidos/total/comisión/a pagar) + sección sugerencias debajo.
- 2026-11-30 · **PDFs mejorados (backend)**: `StyledPDF` con barra azul marca, cajas resumen naranja, tablas con filas alternas, footer paginado. Aplicado a pedidos, movimientos, registros y recibo.
- 2026-11-30 · **Filtros en panel Pedidos admin**: chips fecha (Todos/Hoy/Semana/Mes/Rango), dropdown estado (8 estados + Todos), autocomplete proveedor con botón limpiar. `AsyncView` recarga por `refreshKey`.
- 2026-11-30 · **Referidos en Registros**: cada usuario muestra "Referido por: X · Código: Y" si aplica. Backend expone `referrer_name`, `referral_code`, `referred_by`.
- 2026-11-30 · **6 reportes en tab Reportes**: (1) pedidos por estado (barra apilada + leyenda), (2) tasa de cierre (card %), (3) ranking proveedores (bar chart + lista), (4) top 10 compradores por gasto, (5) comisión acumulada por mes (bar chart + lista), (6) red de referidos. Todo con datos de endpoints existentes, agregados client-side.
- 2026-12-01 · **v1.14.0+24 — Ponytail ultra batch**:
  - **Búsqueda en pedidos**: TextField client-side filter por código o tienda.
  - **Exportar notificaciones PDF**: botón en AppBar → abre PDF del backend.
  - **Favoritos locales**: heart icon en ProductCard, FavoritesStore (FlutterSecureStorage), página "Mis favoritos" en perfil.
  - **Notificaciones leídas/no leídas**: tabs ChoiceChip + filtro por tipo (DropdownButton).
  - **Filtro pedidos combobox**: reemplaza FilterChips por DropdownButtonFormField con estados closed/cancelled añadidos.
  - **Registros: combobox periodo + rol**: reemplaza FilterChips por 2 DropdownButtonFormField (periodo: Todos/Hoy/Semana/Mes/Año/Rango + rol). Strings date-only para compatibilidad Python.
  - **Chat admin: buscador**: TextField filtra conversaciones por nombre/razón social/correo.
  - **Pie chart pedidos por estado**: `_PieChartPainter` (CustomPainter) reemplaza barra apilada.
  - **Fix appVersion**: hardcode corregido de 1.10.0 → 1.14.0.
