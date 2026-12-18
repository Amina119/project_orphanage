"""Flask extensions, created empty here and attached to the app in create_app().

Keeping them in their own module lets models and services import `db`
without importing the app itself (which would cause circular imports).
"""

from flask_cors import CORS
from flask_migrate import Migrate
from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()
migrate = Migrate()
cors = CORS()
