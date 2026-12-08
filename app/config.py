import logging
import os
from pathlib import Path

log = logging.getLogger(__name__)

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

SECRET_KEY = os.getenv("SECRET_KEY")
if not SECRET_KEY:
    log.warning(
        "SECRET_KEY environment variable is not set - API keys will be stored unencrypted. "
        "Generate one with: python3 -c 'import base64,os;print(base64.urlsafe_b64encode(os.urandom(32)).decode())'"
    )

DATABASE_PATH = os.getenv("DATABASE_PATH", str(DATA_DIR / "uptime-status.db"))
CACHE_INTERVAL = int(os.getenv("CACHE_INTERVAL", "10"))
# Binding to all interfaces is intentional for containerized deployment.
HOST = os.getenv("HOST", "0.0.0.0")  # nosec B104
PORT = int(os.getenv("PORT", "80"))
