FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /srv

COPY requirements.txt .
# Connexion lente ou instable : on réessaie au lieu d'échouer au premier délai dépassé.
RUN pip install --retries 10 --timeout 120 -r requirements.txt

RUN useradd --system --create-home --uid 1000 appuser && chown appuser:appuser /srv \
    && mkdir -p /data/uploads && chown appuser:appuser /data/uploads
COPY --chown=appuser:appuser app ./app
COPY --chown=appuser:appuser tests ./tests
COPY --chown=appuser:appuser ruff.toml ./ruff.toml
COPY --chown=appuser:appuser alembic.ini ./alembic.ini
COPY --chown=appuser:appuser alembic ./alembic
USER appuser

EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
