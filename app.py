import os
from contextlib import contextmanager
from datetime import datetime
from decimal import Decimal

from dotenv import load_dotenv
from flask import Flask, jsonify, request, send_from_directory
import mysql.connector
from mysql.connector import Error

load_dotenv()

app = Flask(__name__, static_folder=".", static_url_path="")


def db_config():
    return {
        "host": os.getenv("MYSQL_HOST", "127.0.0.1"),
        "port": int(os.getenv("MYSQL_PORT", "3306")),
        "user": os.getenv("MYSQL_USER", "root"),
        "password": os.getenv("MYSQL_PASSWORD", ""),
        "database": os.getenv("MYSQL_DATABASE", "beverage_db"),
    }


@contextmanager
def get_connection():
    conn = mysql.connector.connect(**db_config())
    try:
        yield conn
    finally:
        conn.close()


@app.get("/")
def index():
    return send_from_directory(".", "index.html")


@app.get("/api/beverages")
def list_beverages():
    try:
        with get_connection() as conn:
            cursor = conn.cursor(dictionary=True)
            cursor.execute(
                """
                SELECT id, name, description, category, image_path, tag, price
                FROM beverages
                WHERE is_available = 1
                ORDER BY id
                """
            )
            rows = cursor.fetchall()
            cursor.close()
    except Error as exc:
        return jsonify({"error": f"資料庫連線失敗：{exc}"}), 500

    beverages = []
    for row in rows:
        beverages.append(
            {
                "id": row["id"],
                "name": row["name"],
                "description": row["description"],
                "category": row["category"],
                "image": row["image_path"],
                "tag": row["tag"],
                "price": float(row["price"]),
            }
        )

    return jsonify(beverages)


@app.post("/api/orders")
def create_order():
    payload = request.get_json(silent=True) or {}
    customer_name = (payload.get("customer_name") or "").strip()
    customer_phone = (payload.get("customer_phone") or "").strip() or None
    items = payload.get("items") or []

    if not customer_name:
        return jsonify({"error": "請填寫客人姓名"}), 400
    if not items:
        return jsonify({"error": "購物車是空的"}), 400

    try:
        with get_connection() as conn:
            cursor = conn.cursor(dictionary=True)
            conn.start_transaction()

            line_items = []
            total_amount = Decimal("0.00")

            for item in items:
                beverage_id = item.get("beverage_id")
                quantity = item.get("quantity")

                if beverage_id is None or quantity is None:
                    conn.rollback()
                    return jsonify({"error": "訂單明細格式不正確"}), 400

                try:
                    beverage_id = int(beverage_id)
                    quantity = int(quantity)
                except (TypeError, ValueError):
                    conn.rollback()
                    return jsonify({"error": "訂單明細格式不正確"}), 400

                if quantity <= 0:
                    conn.rollback()
                    return jsonify({"error": "數量必須大於 0"}), 400

                cursor.execute(
                    """
                    SELECT id, name, price
                    FROM beverages
                    WHERE id = %s AND is_available = 1
                    """,
                    (beverage_id,),
                )
                beverage = cursor.fetchone()
                if not beverage:
                    conn.rollback()
                    return jsonify({"error": f"找不到飲料品項（id={beverage_id}）"}), 400

                unit_price = Decimal(str(beverage["price"]))
                subtotal = unit_price * quantity
                total_amount += subtotal

                line_items.append(
                    {
                        "beverage_id": beverage["id"],
                        "quantity": quantity,
                        "unit_price": unit_price,
                        "subtotal": subtotal,
                    }
                )

            cursor.execute(
                """
                INSERT INTO orders (customer_name, customer_phone, total_amount, status)
                VALUES (%s, %s, %s, 'PENDING')
                """,
                (customer_name, customer_phone, total_amount),
            )
            order_id = cursor.lastrowid

            for line in line_items:
                cursor.execute(
                    """
                    INSERT INTO order_items (order_id, beverage_id, quantity, unit_price, subtotal)
                    VALUES (%s, %s, %s, %s, %s)
                    """,
                    (
                        order_id,
                        line["beverage_id"],
                        line["quantity"],
                        line["unit_price"],
                        line["subtotal"],
                    ),
                )

            conn.commit()
            cursor.close()
    except Error as exc:
        return jsonify({"error": f"寫入訂單失敗：{exc}"}), 500

    return (
        jsonify(
            {
                "id": order_id,
                "customer_name": customer_name,
                "total_amount": float(total_amount),
                "status": "PENDING",
                "created_at": datetime.now().isoformat(timespec="seconds"),
            }
        ),
        201,
    )


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=True)
