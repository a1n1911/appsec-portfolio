"""
Secure version of payment-api - target after exercise 03.
Copy over app.py when fixing SAST findings.
"""
import os
import secrets
import sqlite3
from flask import Flask, request, jsonify

app = Flask(__name__)

API_SECRET_KEY = os.environ.get("API_SECRET_KEY", "")
OAUTH_CAS_KEY = os.environ.get("OAUTH_CAS_KEY", "")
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


def _current_user():
    return request.headers.get("X-User-Id", "")


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/transfer", methods=["POST"])
def transfer():
    data = request.get_json() or {}
    from_user = data.get("from_user", "")
    to_user = data.get("to_user", "")
    amount = data.get("amount", 0)

    conn = sqlite3.connect(DATABASE)
    conn.execute(
        "INSERT INTO transfers (from_user, to_user, amount) VALUES (?, ?, ?)",
        (from_user, to_user, amount),
    )
    conn.commit()
    conn.close()

    return jsonify({"status": "transferred", "from": from_user, "to": to_user})


@app.route("/hbapi/api/v1/transfers/p2pmobile-incoming", methods=["PUT"])
def p2p_mobile_incoming():
    data = request.get_json() or {}
    from_user = data.get("from_user", data.get("sender", ""))
    to_user = data.get("to_user", data.get("receiver", ""))
    amount = data.get("amount", 0)

    conn = sqlite3.connect(DATABASE)
    conn.execute(
        "INSERT INTO transfers (from_user, to_user, amount) VALUES (?, ?, ?)",
        (from_user, to_user, amount),
    )
    conn.commit()
    conn.close()

    return jsonify({"status": "transferred", "from": from_user, "to": to_user})


@app.route("/balance/<user_id>")
def balance(user_id):
    conn = sqlite3.connect(DATABASE)
    cursor = conn.execute(
        "SELECT SUM(amount) FROM transfers WHERE from_user = ?",
        (user_id,),
    )
    row = cursor.fetchone()
    conn.close()
    return jsonify({"user_id": user_id, "balance": row[0] if row else 0})


@app.route("/api-branch-docs/api/v1/get-docs", methods=["PUT"])
def get_docs():
    data = request.get_json() or {}
    doc_id = data.get("docId", data.get("applicationId"))
    requester = _current_user()

    if not requester:
        return jsonify({"error": "unauthorized"}), 401

    conn = sqlite3.connect(DATABASE)
    cursor = conn.execute(
        "SELECT id, owner, doc_name, content FROM documents WHERE id = ?",
        (doc_id,),
    )
    row = cursor.fetchone()
    conn.close()

    if not row:
        return jsonify({"error": "not found"}), 404
    if row[1] != requester:
        return jsonify({"error": "forbidden"}), 403

    return jsonify({
        "id": row[0],
        "owner": row[1],
        "doc_name": row[2],
        "content": row[3],
    })


@app.route("/verification/otp/sms", methods=["GET"])
def otp_sms():
    phone = request.args.get("phone", "")
    otp = f"{secrets.randbelow(1_000_000):06d}"
    return jsonify({"phone": phone, "status": "sent", "otp_hint": "check SMS"})


if __name__ == "__main__":
    init_db()
    app.run(host="0.0.0.0", port=8080, debug=False)
