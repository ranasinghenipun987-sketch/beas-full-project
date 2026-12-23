import uuid
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from apscheduler.schedulers.background import BackgroundScheduler
from app.api_v1 import router as v1_router
from app.core.config import settings
from app.core.db import get_pool
from app.core.errors import register_error_handlers
from app.jobs.reminders import send_daily_eligibility_reminders

scheduler = BackgroundScheduler(timezone=settings.timezone)

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Only start scheduled DB work when a database connection is configured.
    if get_pool() is not None:
        scheduler.add_job(send_daily_eligibility_reminders, 'cron', hour=8, minute=0,
                          id='daily-eligibility-reminders', replace_existing=True)
        if not scheduler.running: scheduler.start()
    yield
    if scheduler.running: scheduler.shutdown(wait=False)

def create_app() -> FastAPI:
    settings.validate_security()
    app = FastAPI(title=settings.app_name, version='1.0.0', lifespan=lifespan,
                  description='Blood Emergency Alert System academic prototype API')
    origins = [o.strip() for o in settings.cors_origins.split(',') if o.strip()]
    app.add_middleware(CORSMiddleware, allow_origins=origins, allow_credentials=True,
                       allow_methods=['GET','POST','PATCH','PUT','DELETE','OPTIONS'],
                       allow_headers=['Authorization','Content-Type','apikey'])
    @app.middleware('http')
    async def add_request_id(request: Request, call_next):
        request.state.request_id = str(uuid.uuid4())
        response = await call_next(request)
        response.headers['X-Request-ID'] = request.state.request_id
        return response
    register_error_handlers(app)
    @app.get('/health', tags=['Health'])
    def health():
        return {'status':'ok','service':'beas-api'}
    app.include_router(v1_router, prefix=settings.api_v1_prefix)
    return app

app = create_app()
