import os
import socket
import time
import boto3
import psycopg2
from fastapi import FastAPI, HTTPException, Response

app = FastAPI(title="Cloud Platform API")

DB_HOST = os.getenv("DB_HOST", "")
DB_NAME = os.getenv("DB_NAME", "appdb")
DB_USER = os.getenv("DB_USER", "appadmin")
DB_PASS = os.getenv("DB_PASS", "")
APP_S3_BUCKET = os.getenv("APP_S3_BUCKET", "")
HOSTNAME = socket.gethostname()


def get_db_conn():
    return psycopg2.connect(
        host=DB_HOST,
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASS,
        connect_timeout=3,
    )


def init_db():
    if not DB_HOST:
        return
    conn = get_db_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS items (
                    id SERIAL PRIMARY KEY,
                    name VARCHAR(100) NOT NULL,
                    price NUMERIC(10, 2) NOT NULL
                );
                """
            )
            cur.execute("SELECT COUNT(*) FROM items;")
            if cur.fetchone()[0] == 0:
                cur.executemany(
                    "INSERT INTO items (name, price) VALUES (%s, %s);",
                    [
                        ("AWS EKS Cluster", 73.00),
                        ("Nginx Edge Proxy", 8.50),
                        ("RDS PostgreSQL", 15.00),
                    ],
                )
        conn.commit()
    finally:
        conn.close()


@app.on_event("startup")
def startup_event():
    try:
        init_db()
    except Exception as exc:
        # Khong lam crash ngay khi DB dang khoi dong; readinessProbe se tu dieu phoi traffic
        print(f"DB init deferred: {exc}")


@app.get("/api/health")
def health_check():
    if not DB_HOST:
        return {"status": "ok", "pod": HOSTNAME, "db": "unconfigured"}
    try:
        conn = get_db_conn()
        conn.close()
        return {"status": "ok", "pod": HOSTNAME, "db": "connected"}
    except Exception as exc:
        raise HTTPException(status_code=503, detail=f"DB unreachable: {exc}")


@app.get("/api/items")
def list_items(response: Response):
    try:
        init_db()
        conn = get_db_conn()
        with conn.cursor() as cur:
            cur.execute("SELECT id, name, price FROM items ORDER BY id;")
            rows = [
                {"id": r[0], "name": r[1], "price": float(r[2])}
                for r in cur.fetchall()
            ]
        conn.close()
        response.headers["Cache-Control"] = "public, max-age=60"
        return {"served_by_pod": HOSTNAME, "items": rows}
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/api/storage")
def check_irsa_s3():
    if not APP_S3_BUCKET:
        raise HTTPException(status_code=500, detail="APP_S3_BUCKET not set")
    try:
        s3 = boto3.client("s3")
        res = s3.list_objects_v2(Bucket=APP_S3_BUCKET, MaxKeys=5)
        keys = [obj["Key"] for obj in res.get("Contents", [])]
        return {
            "status": "irsa_verified",
            "pod": HOSTNAME,
            "bucket": APP_S3_BUCKET,
            "objects": keys,
        }
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"IRSA S3 error: {exc}")


@app.get("/api/slow")
def slow_endpoint():
    time.sleep(3)
    return {"status": "completed_after_3s", "pod": HOSTNAME}
