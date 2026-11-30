import os

from celery import Celery

REDIS_URL: str = os.environ["REDIS_URL"]

celery_app = Celery("man_digital", broker=REDIS_URL, backend=REDIS_URL)
celery_app.conf.broker_connection_retry_on_startup = True
