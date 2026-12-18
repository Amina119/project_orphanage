from dotenv import load_dotenv
from flask import Flask

load_dotenv()

def create_app():
    app = Flask(__name__)

    from app.routes.health import bp
    app.register_blueprint(bp)

    return app