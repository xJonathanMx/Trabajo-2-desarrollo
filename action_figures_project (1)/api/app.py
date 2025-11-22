import os
import base64
import uuid
from datetime import datetime

from flask import Flask, request, jsonify, send_from_directory
from flask_sqlalchemy import SQLAlchemy
from flask_httpauth import HTTPBasicAuth
from werkzeug.security import generate_password_hash, check_password_hash
from flask_cors import CORS

# ------------------ CONFIG ------------------
app = Flask(__name__)
CORS(app)

app.config["SQLALCHEMY_DATABASE_URI"] = "sqlite:///figures.db"
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

UPLOAD_DIR = os.path.join(os.path.dirname(__file__), "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)

db = SQLAlchemy(app)
auth = HTTPBasicAuth()

# Credenciales demo (en prod usar variables de entorno o DB de usuarios)
USERS = {
    "admin": generate_password_hash("secret")
}

@auth.verify_password
def verify_password(username, password):
    if username in USERS and check_password_hash(USERS.get(username), password):
        return username
    return None

# ------------------ MODELO ------------------
class Figure(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(180), nullable=False)
    description = db.Column(db.Text, nullable=False)
    image_filename = db.Column(db.String(255), nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow, nullable=False)

    def to_dict(self):
        root = request.url_root.rstrip('/')
        return {
            "id": self.id,
            "name": self.name,
            "description": self.description,
            "image_url": f"{root}/uploads/{self.image_filename}",
            "created_at": self.created_at.isoformat()
        }

with app.app_context():
    db.create_all()

# ------------------ ROUTES ------------------
@app.route("/api/figures", methods=["GET"])
@auth.login_required
def list_figures():
    items = Figure.query.order_by(Figure.id.desc()).all()
    return jsonify([i.to_dict() for i in items]), 200

@app.route("/api/figures", methods=["POST"])
@auth.login_required
def create_figure():
    data = request.get_json(silent=True) or {}
    name = (data.get("name") or "").strip()
    description = (data.get("description") or "").strip()
    img_b64 = data.get("image_base64")
    filename = (data.get("image_filename") or "photo.jpg").strip()

    if not name or not description or not img_b64:
        return jsonify({"error": "name, description, image_base64 son requeridos"}), 400

    # decodifica base64
    try:
        raw = base64.b64decode(img_b64, validate=True)
    except Exception:
        return jsonify({"error": "image_base64 inválido"}), 400

    # normaliza extensión
    ext = os.path.splitext(filename)[1].lower()
    if ext not in [".jpg", ".jpeg", ".png", ".webp"]:
        ext = ".jpg"

    safe_name = f"{uuid.uuid4().hex}{ext}"
    path = os.path.join(UPLOAD_DIR, safe_name)
    with open(path, "wb") as f:
        f.write(raw)

    fig = Figure(name=name, description=description, image_filename=safe_name)
    db.session.add(fig)
    db.session.commit()

    return jsonify(fig.to_dict()), 201

@app.route("/uploads/<path:fname>")
def serve_upload(fname):
    return send_from_directory(UPLOAD_DIR, fname, as_attachment=False)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
