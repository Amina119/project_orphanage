import os

from dotenv import load_dotenv
from flask import Flask, jsonify

# Read variables from .env into os.environ (does nothing if .env is missing)
load_dotenv()

app = Flask(__name__)


@app.get("/api/health")
def health():
    """Simple check that the API is running."""
    return jsonify(status="ok")


if __name__ == "__main__":
    debug = os.getenv("FLASK_DEBUG", "0") == "1"
    port = int(os.getenv("PORT", "5000"))
    app.run(host="127.0.0.1", port=port, debug=debug)
