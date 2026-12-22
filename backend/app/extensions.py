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

# Rate limiting. No global default: limits are declared per route.
# Storage is in memory (fine for one server process). With several workers
# or servers, set RATELIMIT_STORAGE_URI to a Redis URL so they share counts.
# Behind a reverse proxy, the client IP needs werkzeug's ProxyFix (deploy step).
from flask_limiter import Limiter  # noqa: E402
from flask_limiter.util import get_remote_address  # noqa: E402

limiter = Limiter(key_func=get_remote_address)

# Admin authentication with JSON Web Tokens (Step 6). Callbacks (blocklist,
# user lookup, French error messages) are registered in app/security.py.
from flask_jwt_extended import JWTManager  # noqa: E402

jwt = JWTManager()
