# API Flask para Action Figures

## Requisitos
- Python 3.10+ recomendado
- venv

## Instalación
```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
# Linux/Mac:
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

Credenciales demo: `admin / secret`

Rutas:
- `GET /api/figures` (auth básica)
- `POST /api/figures` (auth básica)
- `GET /uploads/<fname>` sirve imágenes
