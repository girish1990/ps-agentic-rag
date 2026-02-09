"""
Weather API Server - REST API for the Weather Agent
Provides HTTP endpoints to query weather through the agent
"""

import os
import asyncio
import json
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import Optional
import uvicorn
import boto3
from strands import Agent, tool
from strands.models import BedrockModel
from dotenv import load_dotenv
import requests

load_dotenv()

# Initialize Bedrock client
bedrock_runtime = boto3.client(
    'bedrock-runtime',
    region_name=os.getenv('AWS_REGION', 'us-east-1')
)

# ============================================================================
# Tools (same as agent.py)
# ============================================================================

@tool
def get_current_weather(location: str, units: str = "metric") -> str:
    """Get current weather for a specific location"""
    api_key = os.getenv('WEATHER_API_KEY')
    base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    
    if not api_key:
        return json.dumps({"error": "Weather API key not configured"})
    
    try:
        url = f"{base_url}/weather"
        params = {
            'q': location,
            'appid': api_key,
            'units': units
        }
        
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        weather_info = {
            "location": f"{data.get('name')}, {data.get('sys', {}).get('country')}",
            "temperature": f"{data['main']['temp']}°{'C' if units == 'metric' else 'F'}",
            "feels_like": f"{data['main']['feels_like']}°{'C' if units == 'metric' else 'F'}",
            "description": data['weather'][0]['main'],
            "humidity": f"{data['main']['humidity']}%",
            "pressure": f"{data['main']['pressure']} hPa",
            "wind_speed": f"{data['wind']['speed']} {'m/s' if units == 'metric' else 'mph'}",
            "cloudiness": f"{data['clouds']['all']}%",
        }
        
        return json.dumps(weather_info, indent=2)
    
    except Exception as e:
        return json.dumps({"error": f"Failed to fetch weather: {str(e)}"})


@tool
def get_weather_forecast(location: str, units: str = "metric") -> str:
    """Get 5-day weather forecast"""
    api_key = os.getenv('WEATHER_API_KEY')
    base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    
    if not api_key:
        return json.dumps({"error": "Weather API key not configured"})
    
    try:
        url = f"{base_url}/forecast"
        params = {
            'q': location,
            'appid': api_key,
            'units': units
        }
        
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        forecasts = []
        for item in data['list'][:8]:
            forecasts.append({
                "time": item['dt_txt'],
                "temperature": f"{item['main']['temp']}°{'C' if units == 'metric' else 'F'}",
                "description": item['weather'][0]['main'],
                "humidity": f"{item['main']['humidity']}%",
            })
        
        return json.dumps({
            "location": f"{data['city']['name']}, {data['city']['country']}",
            "forecasts": forecasts
        }, indent=2)
    
    except Exception as e:
        return json.dumps({"error": f"Failed to fetch forecast: {str(e)}"})


@tool
def compare_weather(location1: str, location2: str, units: str = "metric") -> str:
    """Compare weather between two locations"""
    api_key = os.getenv('WEATHER_API_KEY')
    base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    
    if not api_key:
        return json.dumps({"error": "Weather API key not configured"})
    
    try:
        comparison = {}
        
        for location in [location1, location2]:
            url = f"{base_url}/weather"
            params = {
                'q': location,
                'appid': api_key,
                'units': units
            }
            
            response = requests.get(url, params=params, timeout=10)
            response.raise_for_status()
            data = response.json()
            
            comparison[location] = {
                "temperature": f"{data['main']['temp']}°{'C' if units == 'metric' else 'F'}",
                "description": data['weather'][0]['main'],
                "humidity": f"{data['main']['humidity']}%",
            }
        
        return json.dumps(comparison, indent=2)
    
    except Exception as e:
        return json.dumps({"error": f"Comparison failed: {str(e)}"})


# ============================================================================
# Initialize Agent
# ============================================================================

weather_agent = Agent(
    model=BedrockModel(
        model_id=os.getenv('BEDROCK_MODEL_ID', 'anthropic.claude-3-sonnet-20240229-v1:0'),
        client=bedrock_runtime
    ),
    tools=[get_current_weather, get_weather_forecast, compare_weather],
    system_prompt="You are a helpful weather assistant. Use the tools to fetch weather data and provide helpful responses.",
    name="WeatherAssistant"
)

# ============================================================================
# FastAPI Setup
# ============================================================================

app = FastAPI(
    title="Weather Agent API",
    description="REST API for querying weather using AWS Bedrock",
    version="1.0.0"
)

# Request/Response Models
class WeatherQuery(BaseModel):
    query: str
    location: Optional[str] = None
    units: Optional[str] = "metric"

class WeatherResponse(BaseModel):
    query: str
    response: str
    status: str

class HealthResponse(BaseModel):
    status: str
    service: str
    version: str

# ============================================================================
# API Routes
# ============================================================================

@app.get("/health", response_model=HealthResponse)
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "service": "Weather Agent API",
        "version": "1.0.0"
    }


@app.post("/query", response_model=WeatherResponse)
async def query_weather(request: WeatherQuery):
    """
    Query the weather agent with a natural language question
    
    Example:
        {
            "query": "What is the weather in London?",
            "units": "metric"
        }
    """
    try:
        if not request.query:
            raise HTTPException(status_code=400, detail="Query cannot be empty")
        
        # Invoke the agent
        response = await weather_agent.invoke_async(prompt=request.query)
        
        return {
            "query": request.query,
            "response": response,
            "status": "success"
        }
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Agent error: {str(e)}")


@app.get("/weather/{location}")
async def get_weather_direct(location: str, units: str = "metric"):
    """
    Direct endpoint to get current weather for a location
    
    Example:
        GET /weather/London?units=metric
    """
    try:
        api_key = os.getenv('WEATHER_API_KEY')
        base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
        
        if not api_key:
            raise HTTPException(status_code=500, detail="Weather API key not configured")
        
        url = f"{base_url}/weather"
        params = {
            'q': location,
            'appid': api_key,
            'units': units
        }
        
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        return {
            "location": f"{data.get('name')}, {data.get('sys', {}).get('country')}",
            "temperature": data['main']['temp'],
            "description": data['weather'][0]['main'],
            "humidity": data['main']['humidity'],
            "wind_speed": data['wind']['speed'],
            "units": units
        }
    
    except requests.exceptions.HTTPError as e:
        raise HTTPException(status_code=404, detail=f"Location not found: {location}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error: {str(e)}")


@app.get("/forecast/{location}")
async def get_forecast_direct(location: str, units: str = "metric"):
    """
    Direct endpoint to get weather forecast for a location
    
    Example:
        GET /forecast/London?units=metric
    """
    try:
        api_key = os.getenv('WEATHER_API_KEY')
        base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
        
        if not api_key:
            raise HTTPException(status_code=500, detail="Weather API key not configured")
        
        url = f"{base_url}/forecast"
        params = {
            'q': location,
            'appid': api_key,
            'units': units
        }
        
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        forecasts = []
        for item in data['list'][:8]:
            forecasts.append({
                "time": item['dt_txt'],
                "temperature": item['main']['temp'],
                "description": item['weather'][0]['main'],
                "humidity": item['main']['humidity'],
            })
        
        return {
            "location": f"{data['city']['name']}, {data['city']['country']}",
            "forecasts": forecasts,
            "units": units
        }
    
    except requests.exceptions.HTTPError as e:
        raise HTTPException(status_code=404, detail=f"Location not found: {location}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error: {str(e)}")


# ============================================================================
# Server Startup
# ============================================================================

if __name__ == "__main__":
    port = int(os.getenv('API_PORT', 8000))
    print(f"🚀 Starting Weather Agent API on port {port}")
    uvicorn.run(app, host="0.0.0.0", port=port)
