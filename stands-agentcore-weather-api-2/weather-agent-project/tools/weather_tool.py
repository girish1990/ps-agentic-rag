import json

def get_current_weather(location: str) -> str:
    """
    Fetches the current weather for a given location.
    Args:
        location (str): The city and state, e.g., "San Francisco, CA".
    Returns:
        str: A JSON string containing weather information.
    """
    if "San Francisco" in location:
        weather_data = {
            "location": location,
            "temperature": "18°C",
            "conditions": "Partly Cloudy",
            "humidity": "70%",
            "wind_speed": "15 km/h"
        }
    elif "New York" in location:
        weather_data = {
            "location": location,
            "temperature": "10°C",
            "conditions": "Rainy",
            "humidity": "90%",
            "wind_speed": "20 km/h"
        }
    else:
        weather_data = {
            "location": location,
            "temperature": "N/A",
            "conditions": "Unknown",
            "humidity": "N/A",
            "wind_speed": "N/A"
        }
    return json.dumps(weather_data)

if __name__ == '__main__':
    print(get_current_weather("San Francisco, CA"))
    print(get_current_weather("New York, NY"))
    print(get_current_weather("London, UK"))
