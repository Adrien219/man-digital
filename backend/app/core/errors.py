import logging

from fastapi import FastAPI, Request, status
from fastapi.responses import JSONResponse
from sqlalchemy.exc import OperationalError, ProgrammingError

logger = logging.getLogger("uvicorn.error")

DATABASE_UNREACHABLE = "La base de données est injoignable. Vérifiez qu'elle est démarrée."
DATABASE_OUTDATED = "La base de données n'est pas à jour. Lancez « alembic upgrade head »."


def _unavailable(detail: str) -> JSONResponse:
    return JSONResponse(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, content={"detail": detail})


def _database_unreachable(request: Request, exc: Exception) -> JSONResponse:
    logger.error("Base de données injoignable", exc_info=exc)
    return _unavailable(DATABASE_UNREACHABLE)


def _database_query_failed(request: Request, exc: Exception) -> JSONResponse:
    # 42P01 : table absente ; 42703 : colonne absente (migration non appliquée).
    if getattr(getattr(exc, "orig", None), "sqlstate", None) not in {"42P01", "42703"}:
        raise exc
    logger.error("Migration de la base de données manquante", exc_info=exc)
    return _unavailable(DATABASE_OUTDATED)


def register_database_error_handlers(app: FastAPI) -> None:
    """Répond en français, avec les en-têtes CORS, quand la base empêche de servir la requête.

    Sans cela, l'erreur 500 brute part sans en-tête CORS : le navigateur la masque et
    l'application affiche à tort que le serveur est injoignable.
    """
    app.add_exception_handler(OperationalError, _database_unreachable)
    app.add_exception_handler(ProgrammingError, _database_query_failed)
