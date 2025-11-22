# Action Figures App + API Flask

Proyecto de ejemplo con:
- App Flutter (2 pantallas): crear con foto (preview/reemplazo/optimización) y listar.
- API Flask con Basic Auth, SQLite y almacenamiento de imágenes en `/uploads`.

## Backend (API Flask)

```bash
cd api
python -m venv .venv
# Windows: .venv\Scripts\activate
# Linux/Mac:
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

Credenciales por defecto: `admin / secret`

## Frontend (Flutter)

Ajusta `kApiBase` en `lib/main.dart` según tu entorno:
- Android Emulator → `http://10.0.2.2:5000`
- iOS Simulator/Web → `http://localhost:5000`
- Dispositivo físico → `http://IP_DE_TU_PC:5000`

```bash
cd action_figures_app
flutter pub get
flutter run
```

### Android (cleartext HTTP)
Para desarrollo rápido con HTTP, agrega en `AndroidManifest.xml` dentro de `<application ...>`:
```xml
android:usesCleartextTraffic="true"
```
