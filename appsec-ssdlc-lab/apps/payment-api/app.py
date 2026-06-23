"""
Payment API — демо-приложение лабы (намеренно уязвимое).
НЕ деплоить в production. Только для обучения DevSecOps.

Маршруты в стиле banking API, согласованы с docs/api-surface.json для threat modeling.
"""
import os
import sqlite3
from flask import Flask, request, jsonify

app = Flask(__name__)

# НАМЕРЕННО: hardcoded secret для демо Gitleaks
API_SECRET_KEY = "sk-live-4eC39HqLyjWDarjtT1zdp7dc"
# НАМЕРЕННО: паттерн OAuth/CAS partner key (как oauth2/v3/cas/key в API surface)
OAUTH_CAS_KEY = "cas-partner-fintech-lab-8f3a2b1c"

DATABASE = "/tmp/payments.db"


def init_db():
    conn = sqlite3.connect(DATABASE)
    conn.execute(
        "CREATE TABLE IF NOT EXISTS transfers "
        "(id INTEGER PRIMARY KEY, from_user TEXT, to_user TEXT, amount REAL)"
    )
    conn.execute(
        "CREATE TABLE IF NOT EXISTS documents "
        "(id INTEGER PRIMARY KEY, owner TEXT, doc_name TEXT, content TEXT)"
    )
    conn.executemany(
        "INSERT OR IGNORE INTO documents (id, owner, doc_name, content) VALUES (?, ?, ?, ?)",
        [
            (1, "user_alice", "passport.pdf", "Alice passport scan"),
            (2, "user_bob", "loan_agreement.pdf", "Bob loan agreement"),
        ],
    )
    conn.commit()
    conn.close()


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/transfer", methods=["POST"])
def transfer():
    """НАМЕРЕННО: SQL injection для Semgrep."""
    data = request.get_json() or {}
    from_user = data.get("from_user", "")
    to_user = data.get("to_user", "")
    amount = data.get("amount", 0)

    conn = sqlite3.connect(DATABASE)
    query = (
        f"INSERT INTO transfers (from_user, to_user, amount) "
        f"VALUES ('{from_user}', '{to_user}', {amount})"
    )
    conn.execute(query)
    conn.commit()
    conn.close()

    return jsonify({"status": "transferred", "from": from_user, "to": to_user})


@app.route("/hbapi/api/v1/transfers/p2pmobile-incoming", methods=["PUT"])
def p2p_mobile_incoming():
    """P2P-алиас в стиле banking API. НАМЕРЕННО: тот же SQLi, что и /transfer."""
    data = request.get_json() or {}
    from_user = data.get("from_user", data.get("sender", ""))
    to_user = data.get("to_user", data.get("receiver", ""))
    amount = data.get("amount", 0)

    conn = sqlite3.connect(DATABASE)
    query = (
        f"INSERT INTO transfers (from_user, to_user, amount) "
        f"VALUES ('{from_user}', '{to_user}', {amount})"
    )
    conn.execute(query)
    conn.commit()
    conn.close()

    return jsonify({"status": "transferred", "from": from_user, "to": to_user})


@app.route("/balance/<user_id>")
def balance(user_id):
    """НАМЕРЕННО: SQL injection в SELECT."""
    conn = sqlite3.connect(DATABASE)
    query = f"SELECT SUM(amount) FROM transfers WHERE from_user = '{user_id}'"
    cursor = conn.execute(query)
    row = cursor.fetchone()
    conn.close()
    return jsonify({"user_id": user_id, "balance": row[0] if row else 0})


@app.route("/api-branch-docs/api/v1/get-docs", methods=["PUT"])
def get_docs():
    """Эндпоинт документов в стиле banking API. НАМЕРЕННО: IDOR — нет проверки владельца (Semgrep не поймает)."""
    data = request.get_json() or {}
    doc_id = str(data.get("docId", data.get("applicationId", "")))

    conn = sqlite3.connect(DATABASE)
    query = f"SELECT id, owner, doc_name, content FROM documents WHERE id = '{doc_id}'"
    cursor = conn.execute(query)
    row = cursor.fetchone()
    conn.close()

    if not row:
        return jsonify({"error": "not found"}), 404

    return jsonify({
        "id": row[0],
        "owner": row[1],
        "doc_name": row[2],
        "content": row[3],
    })


@app.route("/verification/otp/sms", methods=["GET"])
def otp_sms():
    """OTP в стиле banking API. НАМЕРЕННО: предсказуемый OTP, нет rate limit (design finding)."""
    phone = request.args.get("phone", "")
    return jsonify({"phone": phone, "otp": "123456", "status": "sent"})


if __name__ == "__main__":
    init_db()
    debug = os.environ.get("FLASK_DEBUG", "false").lower() == "true"
    app.run(host="0.0.0.0", port=8080, debug=debug)
