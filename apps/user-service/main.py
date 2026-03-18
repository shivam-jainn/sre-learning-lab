"""
User Service - FastAPI microservice for user management
"""

import os
import time
import logging
from datetime import datetime
from typing import Optional, List
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
from prometheus_fastapi_instrumentator import Instrumentator
import redis.asyncio as redis
import asyncpg

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='{"timestamp": "%(asctime)s", "level": "%(levelname)s", "message": "%(message)s"}'
)
logger = logging.getLogger(__name__)

# Configuration
class Settings:
    DATABASE_URL: str = os.getenv("DATABASE_URL", "postgresql://postgres:postgres@postgres:5432/users")
    REDIS_URL: str = os.getenv("REDIS_URL", "redis://redis:6379")
    APP_VERSION: str = os.getenv("APP_VERSION", "1.0.0")
    ENVIRONMENT: str = os.getenv("ENVIRONMENT", "development")

settings = Settings()

# Database pool
db_pool: Optional[asyncpg.Pool] = None
redis_client: Optional[redis.Redis] = None

# Models
class UserBase(BaseModel):
    email: EmailStr
    full_name: str

class UserCreate(UserBase):
    pass

class User(UserBase):
    id: int
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True

class HealthResponse(BaseModel):
    status: str
    timestamp: str
    version: str
    database: str
    redis: str

# Lifespan context manager
@asynccontextmanager
async def lifespan(app: FastAPI):
    global db_pool, redis_client
    
    # Startup
    logger.info("Starting up services...")
    
    # Connect to database
    try:
        db_pool = await asyncpg.create_pool(
            settings.DATABASE_URL,
            min_size=5,
            max_size=20,
            command_timeout=30
        )
        logger.info("Database pool created")
        
        # Create tables if not exist
        async with db_pool.acquire() as conn:
            await conn.execute("""
                CREATE TABLE IF NOT EXISTS users (
                    id SERIAL PRIMARY KEY,
                    email VARCHAR(255) UNIQUE NOT NULL,
                    full_name VARCHAR(255) NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """)
            logger.info("Database tables verified")
    except Exception as e:
        logger.error(f"Database connection failed: {e}")
    
    # Connect to Redis
    try:
        redis_client = redis.from_url(settings.REDIS_URL, decode_responses=True)
        await redis_client.ping()
        logger.info("Redis connected")
    except Exception as e:
        logger.error(f"Redis connection failed: {e}")
    
    yield
    
    # Shutdown
    logger.info("Shutting down services...")
    if db_pool:
        await db_pool.close()
    if redis_client:
        await redis_client.close()

# FastAPI app
app = FastAPI(
    title="User Service",
    description="Microservice for user management",
    version=settings.APP_VERSION,
    lifespan=lifespan
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Prometheus instrumentation
Instrumentator().instrument(app).expose(app)

# Helper functions
async def get_cache(key: str) -> Optional[str]:
    if redis_client:
        return await redis_client.get(key)
    return None

async def set_cache(key: str, value: str, ttl: int = 300) -> None:
    if redis_client:
        await redis_client.setex(key, ttl, value)

async def invalidate_cache(key: str) -> None:
    if redis_client:
        await redis_client.delete(key)

# Health endpoints
@app.get("/health", response_model=HealthResponse)
async def health():
    db_status = "healthy"
    redis_status = "healthy"
    
    # Check database
    try:
        async with db_pool.acquire() as conn:
            await conn.fetchval("SELECT 1")
    except Exception as e:
        db_status = f"unhealthy: {str(e)}"
    
    # Check Redis
    try:
        await redis_client.ping()
    except Exception as e:
        redis_status = f"unhealthy: {str(e)}"
    
    return HealthResponse(
        status="healthy" if db_status == "healthy" and redis_status == "healthy" else "degraded",
        timestamp=datetime.utcnow().isoformat(),
        version=settings.APP_VERSION,
        database=db_status,
        redis=redis_status
    )

@app.get("/ready")
async def ready():
    """Readiness probe - checks if service can handle requests"""
    if not db_pool:
        raise HTTPException(status_code=503, detail="Database not connected")
    
    try:
        async with db_pool.acquire() as conn:
            await conn.fetchval("SELECT 1")
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"Database error: {e}")
    
    return {"status": "ready"}

# User endpoints
@app.post("/api/users", response_model=User, status_code=201)
async def create_user(user: UserCreate):
    """Create a new user"""
    try:
        async with db_pool.acquire() as conn:
            row = await conn.fetchrow(
                """
                INSERT INTO users (email, full_name)
                VALUES ($1, $2)
                RETURNING id, email, full_name, created_at, updated_at
                """,
                user.email, user.full_name
            )
            
            # Invalidate cache
            await invalidate_cache("users:all")
            
            logger.info(f"Created user: {user.email}")
            return dict(row)
    except asyncpg.UniqueViolationError:
        raise HTTPException(status_code=409, detail="Email already exists")
    except Exception as e:
        logger.error(f"Error creating user: {e}")
        raise HTTPException(status_code=500, detail="Internal server error")

@app.get("/api/users", response_model=List[User])
async def list_users(skip: int = 0, limit: int = 100):
    """List all users with caching"""
    cache_key = f"users:all:{skip}:{limit}"
    
    # Try cache first
    cached = await get_cache(cache_key)
    if cached:
        import json
        return json.loads(cached)
    
    try:
        async with db_pool.acquire() as conn:
            rows = await conn.fetch(
                """
                SELECT id, email, full_name, created_at, updated_at
                FROM users
                ORDER BY created_at DESC
                OFFSET $1 LIMIT $2
                """,
                skip, limit
            )
            
            users = [dict(row) for row in rows]
            
            # Cache for 5 minutes
            import json
            await set_cache(cache_key, json.dumps(users, default=str), 300)
            
            return users
    except Exception as e:
        logger.error(f"Error listing users: {e}")
        raise HTTPException(status_code=500, detail="Internal server error")

@app.get("/api/users/{user_id}", response_model=User)
async def get_user(user_id: int):
    """Get a specific user"""
    cache_key = f"user:{user_id}"
    
    # Try cache first
    cached = await get_cache(cache_key)
    if cached:
        import json
        return json.loads(cached)
    
    try:
        async with db_pool.acquire() as conn:
            row = await conn.fetchrow(
                """
                SELECT id, email, full_name, created_at, updated_at
                FROM users WHERE id = $1
                """,
                user_id
            )
            
            if not row:
                raise HTTPException(status_code=404, detail="User not found")
            
            user = dict(row)
            
            # Cache for 5 minutes
            import json
            await set_cache(cache_key, json.dumps(user, default=str), 300)
            
            return user
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error getting user: {e}")
        raise HTTPException(status_code=500, detail="Internal server error")

@app.put("/api/users/{user_id}", response_model=User)
async def update_user(user_id: int, user: UserCreate):
    """Update a user"""
    try:
        async with db_pool.acquire() as conn:
            row = await conn.fetchrow(
                """
                UPDATE users
                SET email = $1, full_name = $2, updated_at = CURRENT_TIMESTAMP
                WHERE id = $3
                RETURNING id, email, full_name, created_at, updated_at
                """,
                user.email, user.full_name, user_id
            )
            
            if not row:
                raise HTTPException(status_code=404, detail="User not found")
            
            # Invalidate caches
            await invalidate_cache(f"user:{user_id}")
            await invalidate_cache("users:all")
            
            return dict(row)
    except asyncpg.UniqueViolationError:
        raise HTTPException(status_code=409, detail="Email already exists")
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error updating user: {e}")
        raise HTTPException(status_code=500, detail="Internal server error")

@app.delete("/api/users/{user_id}")
async def delete_user(user_id: int):
    """Delete a user"""
    try:
        async with db_pool.acquire() as conn:
            result = await conn.execute(
                "DELETE FROM users WHERE id = $1",
                user_id
            )
            
            if result == "DELETE 0":
                raise HTTPException(status_code=404, detail="User not found")
            
            # Invalidate caches
            await invalidate_cache(f"user:{user_id}")
            await invalidate_cache("users:all")
            
            return {"status": "deleted"}
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error deleting user: {e}")
        raise HTTPException(status_code=500, detail="Internal server error")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
