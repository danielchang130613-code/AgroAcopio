🌱 AgroAcopio — Sistema de Gestión de Centro de Acopio
Sistema completo para la gestión de recepción, control de calidad, inventario FIFO perecedero, despachos y liquidación a productores. El proyecto está compuesto por tres módulos principales: App Móvil (Flutter), Panel Web (React) y Backend (PocketBase).

📐 Arquitectura del Proyecto
text
examen_final/
├── backend/              # Servidor PocketBase (Base de Datos + API + Hooks)
│   ├── pb_data/          # Base de datos SQLite (generada automáticamente)
│   ├── pb_hooks/         # Lógica de negocio en JavaScript (main.pb.js, reglas_centro.js)
│   └── pb_migrations/    # Esquema de la BD y datos de prueba (semilla)
├── mobile/               # Aplicación móvil para Productores (Flutter)
│   ├── lib/screens/      # Pantallas (Acceso, Home, Mis Lotes, Mi Cuenta, Precios)
│   ├── lib/services/     # Comunicación con PocketBase y Caché Offline
│   └── lib/theme/        # Diseño visual "Dashboard Dorado"
└── web/                  # Panel de Administración para el Centro (React + Vite)
    ├── src/components/   # Vistas (Dashboard, Lotes, Inventario, Catálogo, Productores)
    └── src/styles/       # Hoja de estilos global (Paleta Dashboard Dorado)
🛠️ Requisitos Previos
Asegúrate de tener instaladas las siguientes herramientas en tu equipo (Windows recomendado):

Flutter SDK (versión estable 3.35+).

Node.js (versión 18+ para el panel web).

PocketBase (ejecutable descargado y colocado en la carpeta backend/).

🚀 Guía de Inicio Rápido
Sigue estos pasos para levantar todo el sistema en tu entorno local.

Paso 1: Arrancar el Backend (PocketBase)
El backend debe estar siempre encendido, ya que la app móvil y la web dependen de él.

Abre una terminal y navega a la carpeta backend:

powershell
cd backend
Arranca PocketBase (la primera vez creará la base de datos y cargará los datos de prueba):

powershell
.\pocketbase.exe serve
El servidor estará disponible en http://127.0.0.1:8090.

Abre http://127.0.0.1:8090/_/ en tu navegador para crear el superusuario administrador (la primera vez que ejecutes el proyecto).

Nota sobre los Hooks: La carpeta debe llamarse exactamente pb_hooks. Si la renombraste a pb_hooks_off por pruebas, debes devolverle su nombre original para que la generación automática de códigos (LOTE-XXXX y PROD-XXXX) funcione.

Paso 2: Arrancar el Panel Web (React)
Abre una nueva terminal (deja PocketBase corriendo en la anterior).

Navega a la carpeta web:

powershell
cd web
Instala las dependencias (solo la primera vez):

powershell
npm install
Inicia el servidor de desarrollo:

powershell
npm run dev
Abre http://localhost:5173 en tu navegador. Verás el panel de administración con el nuevo diseño oscuro/dorado.

Paso 3: Arrancar la App Móvil (Flutter)
Conecta tu dispositivo Android (con Depuración USB activada) o abre un emulador.

Abre una nueva terminal y navega a la carpeta mobile:

powershell
cd mobile
Descarga las dependencias:

powershell
flutter pub get
Ejecuta la aplicación:

powershell
flutter run
🔌 Conexión de la App al Backend
La app móvil necesita saber dónde está PocketBase. En la pantalla de inicio de la app:

Si usas el Emulador Android: Toca el chip "Emulador Android" (configurará http://10.0.2.2:8090).

Si usas un Teléfono físico por USB: Ejecuta adb reverse tcp:8090 tcp:8090 en tu PC y toca el chip "USB (adb reverse)".

Si usas un Teléfono físico por Wi-Fi: Arranca PocketBase con .\pocketbase.exe serve --http=0.0.0.0:8090 y en la app pon la IPv4 de tu PC (ej. http://192.168.1.45:8090).

Códigos de prueba para ingresar: PROD-0001, PROD-0002, PROD-0004, PROD-0005.

🎨 Características de Diseño (Dashboard Dorado)
Se ha implementado una interfaz unificada tanto para la App Móvil como para el Panel Web:

Paleta de colores: Fondo claro #EDF1F2, paneles blancos, barra lateral oscura #2F3E46 y acentos en dorado #D9A21B.

Modo Oscuro: Totalmente integrado, con fondos #1B2225 y el mismo acento dorado.

Componentes: Tarjetas flotantes con sombra suave, botones con bordes redondeados y badges de estado pastel.

⚙️ Reglas de Negocio Blindadas en el Backend
El archivo pb_hooks/main.pb.js implementa las siguientes garantías transaccionales:

Códigos automáticos e inmutables: PROD-XXXX y LOTE-XXXX son generados por el servidor y no pueden ser alterados.

Máquina de estados: Un lote solo puede avanzar en el orden estricto: anunciado → recibido → en_control → aceptado / rechazado / cancelado.

Valores congelados: Al recibir un lote, se congelan los pesos. Al aceptarlo, se congela el precio por kilo.

Inventario FIFO: El backend impide despachar un lote si hay otro del mismo producto que vence antes.

Inmutabilidad del historial: Los eventos, despachos y pagos no pueden editarse ni borrarse nunca.

📱 Compilar la App para Distribución (APK)
Si necesitas enviar la aplicación a otra persona, puedes generar el archivo APK:

powershell
cd mobile
flutter build apk --release
El archivo se generará en: mobile\build\app\outputs\flutter-apk\app-release.apk.
(Nota: El evaluador deberá configurar la URL de PocketBase en la pantalla de inicio de la app para conectarse a tu servidor).

🧪 Datos de Prueba Incluidos
La migración de base de datos (pb_migrations/1732838401_seed_datos_prueba.js) carga automáticamente:

6 Productores (uno de ellos sin lotes).

4 Productos (con distintos días de vida útil).

3 Puntos de venta.

12 Lotes que cubren todas las etapas del flujo.

Despachos y pagos de prueba.