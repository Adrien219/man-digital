from collections import defaultdict, deque
from time import monotonic

from fastapi import HTTPException, Request, status

from app.core.config import get_settings

# Limitation de débit en mémoire (par processus) pour /auth.
_ATTEMPTS: dict[str, deque[float]] = defaultdict(deque)


def enforce_login_rate_limit(request: Request) -> None:
    settings = get_settings()
    now = monotonic()
    window = settings.login_rate_limit_window_seconds
    max_attempts = settings.login_rate_limit_max_attempts
    client_ip = request.client.host if request.client else "unknown"
    key = f"login:{client_ip}"
    bucket = _ATTEMPTS[key]
    while bucket and now - bucket[0] > window:
        bucket.popleft()
    if len(bucket) >= max_attempts:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Trop de tentatives de connexion. Réessayez plus tard.",
        )
    bucket.append(now)


def reset_login_rate_limits() -> None:
    _ATTEMPTS.clear()
