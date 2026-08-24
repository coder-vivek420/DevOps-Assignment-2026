"""
NimbusCart API
Flask REST API exposing:
  GET  /health  -> 200 {"status":"ok"}   (no DB dependency)
  GET  /items   -> JSON array of products
  POST /items   -> insert a product row, return created row with id
The app creates its own schema on first boot (CREATE TABLE IF NOT EXISTS)
with a connection retry loop, so nobody needs to connect to the DB by hand.
"""
import os
import time
import logging
from flask import Flask, request, jsonify
import psycopg2
import psycopg2.extras
logging.basicConfig(level=logging.INFO)
log = logging.getLogger("nimbuscart-api")
app = Flask(__name__)
DB_HOST = os.environ.get("DB_HOST", "localhost")
DB_PORT = os.environ.get("DB_PORT", "5432")
DB_NAME = os.environ.get("DB_NAME", "nimbuscart")
DB_USER = os.environ.get("DB_USER", "nimbuscart")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "nimbuscart")
CREATE_TABLE_SQL = """
CREATE TABLE IF NOT EXISTS products (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    stock INTEGER NOT NULL
);
"""
def get_connection():
    """Open a new DB connection. Caller is responsible for closing it."""
    return psycopg2.connect(
    host=DB_HOST,
    port=DB_PORT,
    dbname=DB_NAME,
    user=DB_USER,
    password=DB_PASSWORD,
    connect_timeout=5,
    sslmode="require",
)
def init_schema(max_attempts=30, delay_seconds=2):
    """
    Retry connecting to the DB until it's reachable (RDS / container DB may
    still be booting), then create the products table if it doesn't exist.
    This is the ONLY place the schema is created — never done manually.
    """
    for attempt in range(1, max_attempts + 1):
        try:
            conn = get_connection()
            conn.autocommit = True
            with conn.cursor() as cur:
                cur.execute(CREATE_TABLE_SQL)
            conn.close()
            log.info("Schema ready after %d attempt(s).", attempt)
            return
        except Exception as exc:  # noqa: BLE001
            log.warning("DB not ready yet (attempt %d/%d): %s", attempt, max_attempts, exc)
            time.sleep(delay_seconds)
    log.error("Could not initialize schema after %d attempts. API will still boot; "
              "/items will fail until the DB is reachable.", max_attempts)
@app.route("/health", methods=["GET"])
def health():
    # Deliberately no DB call here — this is an infra-level liveness check.
    return jsonify(status="ok"), 200
@app.route("/items", methods=["GET"])
def get_items():
    try:
        conn = get_connection()
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute("SELECT id, name, price, stock FROM products ORDER BY id;")
            rows = cur.fetchall()
        conn.close()
        items = [
            {"id": r["id"], "name": r["name"], "price": float(r["price"]), "stock": r["stock"]}
            for r in rows
        ]
        return jsonify(items), 200
    except Exception as exc:  # noqa: BLE001
        log.exception("GET /items failed")
        return jsonify(error=str(exc)), 500
@app.route("/items", methods=["POST"])
def create_item():
    body = request.get_json(silent=True) or {}
    name = body.get("name")
    price = body.get("price")
    stock = body.get("stock")
    if name is None or price is None or stock is None:
        return jsonify(error="name, price and stock are required"), 400
    try:
        conn = get_connection()
        conn.autocommit = True
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(
                "INSERT INTO products (name, price, stock) VALUES (%s, %s, %s) "
                "RETURNING id, name, price, stock;",
                (name, price, stock),
            )
            row = cur.fetchone()
        conn.close()
        return jsonify(
            {"id": row["id"], "name": row["name"], "price": float(row["price"]), "stock": row["stock"]}
        ), 201
    except Exception as exc:  # noqa: BLE001
        log.exception("POST /items failed")
        return jsonify(error=str(exc)), 500
# Schema init runs at import time so it also fires under gunicorn workers.
init_schema()
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
