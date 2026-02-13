"""
FastAPI server for the News Agent
Provides REST endpoints for news fetching
"""

import json
import logging
import os
from typing import Optional

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import uvicorn

from agent import NewsAgent

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="News Fetcher Agent",
    description="AWS Bedrock-powered news fetching agent",
    version="1.0.0",
)

# Global agent instance
agent = None


class NewsRequest(BaseModel):
    """Request model for news fetching"""
    message: str
    max_iterations: Optional[int] = 10


class NewsResponse(BaseModel):
    """Response model for news fetching"""
    status: str
    response: Optional[str] = None
    error: Optional[str] = None
    iterations: Optional[int] = None


@app.on_event("startup")
async def startup_event():
    """Initialize agent on startup"""
    global agent
    try:
        model_id = os.getenv("MODEL_ID", "anthropic.claude-3-sonnet-20240229-v1:0")
        agent = NewsAgent(model_id=model_id)
        logger.info("News Agent initialized successfully")
    except Exception as e:
        logger.error(f"Failed to initialize agent: {str(e)}")
        agent = None


@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "service": "News Fetcher Agent",
        "version": "1.0.0",
    }


@app.post("/news", response_model=NewsResponse)
async def fetch_news(request: NewsRequest):
    """
    Fetch news based on user request
    
    Args:
        request: News request with message and optional max_iterations
        
    Returns:
        News response with articles and summary
    """
    if not agent:
        raise HTTPException(
            status_code=503,
            detail="Agent not initialized. Check AWS credentials and configuration.",
        )
    
    try:
        logger.info(f"Processing news request: {request.message}")
        result = agent.run(
            user_message=request.message,
            max_iterations=request.max_iterations,
        )
        
        return NewsResponse(
            status=result.get("status"),
            response=result.get("response"),
            error=result.get("error"),
            iterations=result.get("iterations"),
        )
    except Exception as e:
        logger.error(f"Error processing request: {str(e)}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/")
async def root():
    """Root endpoint with API information"""
    return {
        "name": "News Fetcher Agent",
        "description": "AWS Bedrock-powered news fetching agent with tool use",
        "endpoints": {
            "health": "GET /health",
            "fetch_news": "POST /news",
            "docs": "GET /docs",
            "openapi": "GET /openapi.json",
        },
        "example_request": {
            "message": "Get me the latest technology news and summarize what's trending"
        },
    }


@app.post("/chat")
async def chat(request: NewsRequest):
    """
    Chat endpoint (alias for /news)
    
    Args:
        request: Chat request with message
        
    Returns:
        Chat response
    """
    return await fetch_news(request)


if __name__ == "__main__":
    port = int(os.getenv("PORT", "8000"))
    uvicorn.run(
        app,
        host="0.0.0.0",
        port=port,
        log_level="info",
    )
