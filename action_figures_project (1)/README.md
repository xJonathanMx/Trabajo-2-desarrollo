# Proyecto completo: Flutter + API Flask (Basic Auth)

Estructura:
- `action_figures_app/` → App Flutter (crear/listar figuras con foto)
- `api/` → API Flask (SQLite, Basic Auth, sirve imágenes)

## Pasos rápidos

1) **Levanta la API**:
```bash
cd api
python -m venv .venv
# Windows: .venv\Scripts\activate
# Linux/Mac: source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

2) **Ejecuta Flutter** (ajusta `kApiBase` si no usas emulador Android):
```bash
cd action_figures_app
flutter pub get
flutter run
```

> Android Emulator: `kApiBase = http://10.0.2.2:5000`  
> iOS/Web: `kApiBase = http://localhost:5000`

Listo 🤖
