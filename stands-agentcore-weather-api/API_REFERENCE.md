# Weather Agent - REST API Documentation

## Base URL

**Development**: `http://localhost:8000`
**Production**: `http://<LoadBalancer-URL>`

## API Endpoints

### 1. Health Check

**Endpoint**: `GET /health`

**Description**: Check if the API server is running

**Response**:
```json
{
  "status": "healthy",
  "service": "Weather Agent API",
  "version": "1.0.0"
}
```

**cURL Example**:
```bash
curl http://localhost:8000/health
```

---

### 2. Query Agent (Natural Language)

**Endpoint**: `POST /query`

**Description**: Send natural language query to the weather agent

**Request Body**:
```json
{
  "query": "What is the weather in London?",
  "units": "metric"
}
```

**Response**:
```json
{
  "query": "What is the weather in London?",
  "response": "The weather in London, GB is currently Rainy with a temperature of 8°C...",
  "status": "success"
}
```

**cURL Example**:
```bash
curl -X POST http://localhost:8000/query \
  -H "Content-Type: application/json" \
  -d '{
    "query": "What is the weather in London?",
    "units": "metric"
  }'
```

**Python Example**:
```python
import requests

response = requests.post('http://localhost:8000/query', json={
    'query': 'What is the weather in London?',
    'units': 'metric'
})
print(response.json())
```

**JavaScript Example**:
```javascript
fetch('http://localhost:8000/query', {
  method: 'POST',
  headers: {'Content-Type': 'application/json'},
  body: JSON.stringify({
    query: 'What is the weather in London?',
    units: 'metric'
  })
})
.then(r => r.json())
.then(data => console.log(data))
```

---

### 3. Get Current Weather (Direct)

**Endpoint**: `GET /weather/{location}`

**Description**: Get current weather for a specific location

**Parameters**:
- `location` (path): City name or "city,country"
- `units` (query): "metric" or "imperial" (default: "metric")

**Response**:
```json
{
  "location": "London, GB",
  "temperature": 8.5,
  "description": "Rainy",
  "humidity": 85,
  "wind_speed": 4.2,
  "units": "metric"
}
```

**cURL Examples**:
```bash
# Basic query
curl http://localhost:8000/weather/London

# With country code
curl "http://localhost:8000/weather/London,UK"

# Imperial units
curl "http://localhost:8000/weather/NewYork?units=imperial"

# Multiple words
curl "http://localhost:8000/weather/Los%20Angeles"
```

**Python Example**:
```python
import requests

response = requests.get('http://localhost:8000/weather/London', 
                       params={'units': 'metric'})
weather = response.json()
print(f"Temperature: {weather['temperature']}°C")
print(f"Description: {weather['description']}")
```

---

### 4. Get Weather Forecast (Direct)

**Endpoint**: `GET /forecast/{location}`

**Description**: Get 5-day forecast for a location

**Parameters**:
- `location` (path): City name or "city,country"
- `units` (query): "metric" or "imperial" (default: "metric")

**Response**:
```json
{
  "location": "London, GB",
  "units": "metric",
  "forecasts": [
    {
      "time": "2026-02-02 12:00:00",
      "temperature": 9.5,
      "description": "Rainy",
      "humidity": 82
    },
    {
      "time": "2026-02-02 15:00:00",
      "temperature": 10.2,
      "description": "Cloudy",
      "humidity": 78
    }
  ]
}
```

**cURL Example**:
```bash
curl "http://localhost:8000/forecast/Paris?units=metric"
```

**Python Example**:
```python
import requests

response = requests.get('http://localhost:8000/forecast/Paris')
forecast = response.json()
for item in forecast['forecasts'][:3]:
    print(f"{item['time']}: {item['temperature']}°C, {item['description']}")
```

---

## Request Parameters

### Query Agent Parameters

| Parameter | Type | Default | Required | Description |
|-----------|------|---------|----------|-------------|
| query | string | - | Yes | Natural language question |
| units | string | metric | No | "metric" or "imperial" |
| location | string | - | No | Specific location (optional) |

### Direct Weather Parameters

| Parameter | Type | Default | Required | Description |
|-----------|------|---------|----------|-------------|
| location | string | - | Yes | City name in URL |
| units | string | metric | No | "metric" or "imperial" |

---

## Response Codes

| Code | Meaning | Example |
|------|---------|---------|
| 200 | Success | Weather data returned |
| 400 | Bad Request | Missing required parameter |
| 404 | Not Found | Location not found |
| 500 | Server Error | API or Bedrock error |

---

## Error Responses

### 404 Not Found (Location)
```json
{
  "detail": "Location not found: InvalidCity"
}
```

### 400 Bad Request (Missing Query)
```json
{
  "detail": "Query cannot be empty"
}
```

### 500 Server Error
```json
{
  "detail": "Agent error: Connection timeout"
}
```

---

## Rate Limiting

- **Limit**: 1000 calls/day (OpenWeatherMap free tier)
- **Reset**: Daily at midnight UTC
- **Status**: Returned in response headers (if applicable)

---

## Response Headers

```
Content-Type: application/json
X-Request-ID: uuid-string
X-Response-Time: 123ms
```

---

## Example Workflows

### Workflow 1: Get Weather for Multiple Cities

```python
import requests
import json

cities = ['London', 'Paris', 'Tokyo', 'NewYork']
api_url = 'http://localhost:8000'

for city in cities:
    response = requests.get(f'{api_url}/weather/{city}')
    if response.status_code == 200:
        data = response.json()
        print(f"{data['location']}: {data['temperature']}°C - {data['description']}")
    else:
        print(f"Error getting weather for {city}")
```

### Workflow 2: Natural Language with Agent

```python
import requests

queries = [
    "Which city has the best weather today?",
    "Compare weather in London and Paris",
    "What's the 5-day forecast for Tokyo?",
    "Is it going to rain in Berlin?"
]

for query in queries:
    response = requests.post('http://localhost:8000/query', json={
        'query': query,
        'units': 'metric'
    })
    result = response.json()
    print(f"Q: {result['query']}")
    print(f"A: {result['response']}\n")
```

### Workflow 3: Web Dashboard

```html
<!DOCTYPE html>
<html>
<head>
    <title>Weather Agent Dashboard</title>
</head>
<body>
    <input type="text" id="city" placeholder="Enter city">
    <button onclick="getWeather()">Get Weather</button>
    <div id="result"></div>

    <script>
    function getWeather() {
        const city = document.getElementById('city').value;
        fetch(`http://localhost:8000/weather/${city}`)
            .then(r => r.json())
            .then(data => {
                document.getElementById('result').innerHTML = `
                    <h2>${data.location}</h2>
                    <p>Temperature: ${data.temperature}°C</p>
                    <p>Condition: ${data.description}</p>
                    <p>Humidity: ${data.humidity}%</p>
                `;
            })
            .catch(e => console.error(e));
    }
    </script>
</body>
</html>
```

---

## Integration Examples

### Python Client Library

```python
import requests
from typing import Dict, Optional

class WeatherAgent:
    def __init__(self, base_url: str = 'http://localhost:8000'):
        self.base_url = base_url
    
    def query(self, question: str, units: str = 'metric') -> str:
        """Send natural language query to agent"""
        response = requests.post(f'{self.base_url}/query', json={
            'query': question,
            'units': units
        })
        return response.json()['response']
    
    def get_weather(self, location: str, units: str = 'metric') -> Dict:
        """Get current weather"""
        response = requests.get(f'{self.base_url}/weather/{location}',
                               params={'units': units})
        return response.json()
    
    def get_forecast(self, location: str) -> Dict:
        """Get 5-day forecast"""
        response = requests.get(f'{self.base_url}/forecast/{location}')
        return response.json()

# Usage
agent = WeatherAgent()
print(agent.query("What's the weather in London?"))
weather = agent.get_weather("Paris")
print(f"Paris: {weather['temperature']}°C")
```

### Node.js/JavaScript Client

```javascript
class WeatherAgent {
    constructor(baseUrl = 'http://localhost:8000') {
        this.baseUrl = baseUrl;
    }

    async query(question, units = 'metric') {
        const response = await fetch(`${this.baseUrl}/query`, {
            method: 'POST',
            headers: {'Content-Type': 'application/json'},
            body: JSON.stringify({query: question, units})
        });
        const data = await response.json();
        return data.response;
    }

    async getWeather(location, units = 'metric') {
        const response = await fetch(
            `${this.baseUrl}/weather/${location}?units=${units}`
        );
        return response.json();
    }

    async getForecast(location) {
        const response = await fetch(`${this.baseUrl}/forecast/${location}`);
        return response.json();
    }
}

// Usage
const agent = new WeatherAgent();
agent.query("What's the weather in London?")
    .then(response => console.log(response));
```

---

## Testing with cURL

### Test All Endpoints

```bash
#!/bin/bash

BASE_URL="http://localhost:8000"

echo "1. Health Check"
curl $BASE_URL/health

echo -e "\n\n2. Get Weather"
curl "$BASE_URL/weather/London?units=metric"

echo -e "\n\n3. Get Forecast"
curl "$BASE_URL/forecast/Paris"

echo -e "\n\n4. Query Agent"
curl -X POST $BASE_URL/query \
  -H "Content-Type: application/json" \
  -d '{"query": "Weather in Tokyo?", "units": "metric"}'
```

---

## Swagger/OpenAPI Documentation

Visit the interactive API docs:
```
http://localhost:8000/docs
```

This provides:
- Full endpoint documentation
- Request/response schemas
- Interactive testing interface
- Auto-generated code examples

---

## Performance Considerations

1. **Caching**: Direct endpoints are faster than agent queries
2. **Agent Queries**: Use for natural language understanding
3. **Rate Limits**: Monitor OpenWeatherMap API rate limits
4. **Timeouts**: Default 10s per request

---

## Security Notes

1. Never expose API keys in client-side code
2. Use HTTPS in production
3. Implement CORS if needed
4. Add authentication layer for production

---

**Last Updated:** February 2, 2026
