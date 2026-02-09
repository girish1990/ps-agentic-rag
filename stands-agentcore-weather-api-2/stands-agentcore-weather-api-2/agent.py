"""
Weather Agent - Get current weather using AWS Bedrock and Strands
Fetches weather data from OpenWeatherMap API and uses Claude for intelligent responses
"""

import os
import asyncio
import json
import requests
from typing import Optional
from strands import Agent, tool
from strands.models import BedrockModel
from dotenv import load_dotenv
import boto3

load_dotenv()

# Initialize Bedrock client
bedrock_runtime = boto3.client(
    'bedrock-runtime',
    region_name=os.getenv('AWS_REGION', 'us-east-1')
)

# ============================================================================
# Define Tools the Agent Can Use
# ============================================================================

@tool
def get_current_weather(location: str, units: str = "metric") -> str:
    """
    Get current weather for a specific location.
    
    Args:
        location: City name or "city,country" format (e.g., "London,UK")
        units: "metric" for Celsius, "imperial" for Fahrenheit
    
    Returns:
        JSON string with weather information
    """
    api_key = os.getenv('WEATHER_API_KEY')
    base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    
    if not api_key:
        return json.dumps({
            "error": "Weather API key not configured. Set WEATHER_API_KEY in .env"
        })
    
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
        
        # Extract relevant information
        weather_info = {
            "location": f"{data.get('name')}, {data.get('sys', {}).get('country')}",
            "temperature": f"{data['main']['temp']}°{'C' if units == 'metric' else 'F'}",
            "feels_like": f"{data['main']['feels_like']}°{'C' if units == 'metric' else 'F'}",
            "description": data['weather'][0]['main'],
            "humidity": f"{data['main']['humidity']}%",
            "pressure": f"{data['main']['pressure']} hPa",
            "wind_speed": f"{data['wind']['speed']} {'m/s' if units == 'metric' else 'mph'}",
            "cloudiness": f"{data['clouds']['all']}%",
            "visibility": f"{data.get('visibility', 'N/A')} m",
        }
        
        return json.dumps(weather_info, indent=2)
    
    except requests.exceptions.RequestException as e:
        return json.dumps({
            "error": f"Failed to fetch weather: {str(e)}"
        })
    except KeyError as e:
        return json.dumps({
            "error": f"Invalid response format: {str(e)}"
        })


@tool
def get_weather_forecast(location: str, units: str = "metric") -> str:
    """
    Get 5-day weather forecast for a location.
    
    Args:
        location: City name or "city,country" format
        units: "metric" for Celsius, "imperial" for Fahrenheit
    
    Returns:
        JSON string with forecast information
    """
    api_key = os.getenv('WEATHER_API_KEY')
    base_url = os.getenv('WEATHER_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    
    if not api_key:
        return json.dumps({
            "error": "Weather API key not configured"
        })
    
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
        
        # Extract forecast data
        forecasts = []
        for item in data['list'][:8]:  # Get first 2 days (8 forecasts x 3 hours)
            forecasts.append({
                "time": item['dt_txt'],
                "temperature": f"{item['main']['temp']}°{'C' if units == 'metric' else 'F'}",
                "description": item['weather'][0]['main'],
                "humidity": f"{item['main']['humidity']}%",
                "wind_speed": f"{item['wind']['speed']} {'m/s' if units == 'metric' else 'mph'}"
            })
        
        forecast_data = {
            "location": f"{data['city']['name']}, {data['city']['country']}",
            "forecasts": forecasts
        }
        
        return json.dumps(forecast_data, indent=2)
    
    except requests.exceptions.RequestException as e:
        return json.dumps({
            "error": f"Failed to fetch forecast: {str(e)}"
        })


@tool
def compare_weather(location1: str, location2: str, units: str = "metric") -> str:
    """
    Compare weather between two locations.
    
    Args:
        location1: First city name
        location2: Second city name
        units: "metric" or "imperial"
    
    Returns:
        JSON string with comparison
    """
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
                "wind_speed": f"{data['wind']['speed']} {'m/s' if units == 'metric' else 'mph'}"
            }
        
        return json.dumps(comparison, indent=2)
    
    except Exception as e:
        return json.dumps({"error": f"Comparison failed: {str(e)}"})


# ============================================================================
# Initialize the Agent with AWS Bedrock
# ============================================================================

weather_agent = Agent(
    model=BedrockModel(
        model_id=os.getenv('BEDROCK_MODEL_ID', 'anthropic.claude-3-sonnet-20240229-v1:0'),
        client=bedrock_runtime
    ),
    tools=[get_current_weather, get_weather_forecast, compare_weather],
    system_prompt="""You are a helpful weather assistant with access to real-time weather data.
    
Your capabilities:
- Get current weather for any location
- Provide 5-day weather forecasts
- Compare weather between two locations
- Give helpful recommendations based on weather conditions

When users ask about weather:
1. Use the appropriate tool to fetch current data
2. Provide clear, user-friendly responses
3. Include relevant details like temperature, conditions, and recommendations
4. If a forecast is requested, retrieve and summarize the forecast data

Be conversational and helpful. If you don't have the right tool, explain what information you would need.""",
    name="WeatherAssistant"
)


# ============================================================================
# Interactive CLI Loop
# ============================================================================

async def main():
    """Main interactive loop for the weather agent"""
    print("🌤️  Weather Agent - Powered by AWS Bedrock and OpenWeatherMap")
    print("=" * 60)
    print("Ask me about weather conditions, forecasts, or comparisons!")
    print("Examples:")
    print("  - 'What is the weather in London?'")
    print("  - 'Give me the forecast for Tokyo'")
    print("  - 'Compare weather between Paris and Berlin'")
    print("\nType 'quit' or 'exit' to stop")
    print("=" * 60)
    
    while True:
        try:
            user_input = input("\n🙋 You: ").strip()
            
            if not user_input:
                continue
            
            if user_input.lower() in ['quit', 'exit']:
                print("\n👋 Goodbye! Stay weather-aware!")
                break
            
            print("\n🤖 Agent: Thinking...\n")
            
            # Invoke agent with user input
            response = await weather_agent.invoke_async(prompt=user_input)
            print(f"🤖 Agent: {response}\n")
        
        except KeyboardInterrupt:
            print("\n\n👋 Goodbye! Stay weather-aware!")
            break
        except Exception as e:
            print(f"\n❌ Error: {str(e)}")
            print("Please try again or type 'quit' to exit.\n")


if __name__ == "__main__":
    asyncio.run(main())
