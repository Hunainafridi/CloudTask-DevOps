from flask import Flask, jsonify, request, render_template
import psycopg2
import os

app = Flask(__name__)


def get_db_connection():
    return psycopg2.connect(
        host=os.getenv("DB_HOST", "database"),
        database=os.getenv("POSTGRES_DB"),
        user=os.getenv("POSTGRES_USER"),
        password=os.getenv("POSTGRES_PASSWORD"),
        port=os.getenv("DB_PORT", "5432"),
        connect_timeout=5
    )


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/health")
def health():
    try:
        conn = get_db_connection()
        conn.close()
        return jsonify({"status": "healthy"}), 200
    except Exception:
        app.logger.exception("Database health check failed")
        return jsonify({"status": "unhealthy"}), 503


@app.route("/api/tasks", methods=["GET"])
def get_tasks():
    conn = get_db_connection()

    try:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT id, title, description, completed
                FROM tasks
                ORDER BY id DESC
            """)

            tasks = [
                {
                    "id": row[0],
                    "title": row[1],
                    "description": row[2],
                    "completed": row[3]
                }
                for row in cur.fetchall()
            ]

        return jsonify(tasks)
    finally:
        conn.close()


@app.route("/api/tasks", methods=["POST"])
def create_task():
    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return jsonify({"error": "Invalid JSON"}), 400

    title = data.get("title", "")
    description = data.get("description", "")

    if not isinstance(title, str) or not title.strip():
        return jsonify({"error": "Title is required"}), 400

    if len(title) > 255:
        return jsonify({"error": "Title is too long"}), 400

    if not isinstance(description, str):
        return jsonify({"error": "Invalid description"}), 400

    conn = get_db_connection()

    try:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO tasks (title, description) VALUES (%s, %s)",
                (title.strip(), description)
            )

        conn.commit()
        return jsonify({"message": "Task created"}), 201
    finally:
        conn.close()


@app.route("/api/tasks/<int:task_id>", methods=["PUT"])
def update_task(task_id):
    conn = get_db_connection()

    try:
        with conn.cursor() as cur:
            cur.execute(
                "UPDATE tasks SET completed = NOT completed WHERE id = %s",
                (task_id,)
            )

            if cur.rowcount == 0:
                return jsonify({"error": "Task not found"}), 404

        conn.commit()
        return jsonify({"message": "Task updated"})
    finally:
        conn.close()


@app.route("/api/tasks/<int:task_id>", methods=["DELETE"])
def delete_task(task_id):
    conn = get_db_connection()

    try:
        with conn.cursor() as cur:
            cur.execute(
                "DELETE FROM tasks WHERE id = %s",
                (task_id,)
            )

            if cur.rowcount == 0:
                return jsonify({"error": "Task not found"}), 404

        conn.commit()
        return jsonify({"message": "Task deleted"})
    finally:
        conn.close()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
