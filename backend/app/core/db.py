from collections.abc import Iterator
from contextlib import contextmanager
import psycopg2
from psycopg2.extras import RealDictCursor
from app.core.config import settings


class _CompatConnection:
    """Thin wrapper around psycopg2 so existing conn.execute(...) calls work unchanged."""

    def __init__(self, raw_conn):
        self._conn = raw_conn

    def execute(self, query, params=None):
        cur = self._conn.cursor(cursor_factory=RealDictCursor)
        cur.execute(query, params)
        return cur


def get_pool():
    """Return truthy value when DATABASE_URL is configured."""
    return True if settings.database_url else None


@contextmanager
def get_conn() -> Iterator[_CompatConnection]:
    if not settings.database_url:
        raise RuntimeError("DATABASE_URL is not configured")
    raw_conn = psycopg2.connect(settings.database_url)
    try:
        yield _CompatConnection(raw_conn)
        raw_conn.commit()
    except Exception:
        raw_conn.rollback()
        raise
    finally:
        raw_conn.close()