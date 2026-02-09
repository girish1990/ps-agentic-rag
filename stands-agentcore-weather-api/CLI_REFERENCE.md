# Weather Agent - CLI Reference

## Interactive Agent Commands

### Starting the Agent
```bash
bash start-dev.sh
```

### Example Queries

#### Weather Information
```
Q: "What's the current weather in London?"
Q: "Tell me about the weather in Tokyo"
Q: "How's the weather in Paris right now?"
Q: "Is it raining in Berlin?"
Q: "What's the temperature in Sydney?"
```

#### Forecasts
```
Q: "Give me the 5-day forecast for New York"
Q: "What's the weather forecast for Barcelona?"
Q: "Will it rain in Moscow next week?"
Q: "How's the weather prediction for Bangkok?"
```

#### Comparisons
```
Q: "Compare weather between London and Paris"
Q: "Which city is warmer: NYC or LA?"
Q: "Is it rainier in Seattle or Portland?"
Q: "Weather comparison: Tokyo vs Bangkok"
```

#### Advanced Queries
```
Q: "What locations have the warmest weather?"
Q: "Where should I travel for sunny weather?"
Q: "Give me weather for London and compare with Rome"
Q: "Check weather in 5 cities: London, Paris, Tokyo, NYC, Sydney"
```

---

## Response Examples

### Current Weather Response
```
🤖 Agent: The weather in London, GB is currently Rainy with a temperature 
of 8°C, feels like 6°C. Humidity is 85% and wind speed is 4.2 m/s. 
It's quite wet out there, so you might want to bring an umbrella!
```

### Forecast Response
```
🤖 Agent: Here's the 5-day forecast for Paris, FR:

Today: Cloudy, 12°C, Humidity: 70%
Tomorrow: Rainy, 10°C, Humidity: 80%
Day 3: Partly Cloudy, 14°C, Humidity: 65%
Day 4: Sunny, 16°C, Humidity: 55%
Day 5: Sunny, 18°C, Humidity: 50%

It looks like you'll want to wait until mid-week for the best weather!
```

### Comparison Response
```
🤖 Agent: Weather Comparison between London and Paris:

London:
- Temperature: 8°C
- Conditions: Rainy
- Humidity: 85%
- Wind: 4.2 m/s

Paris:
- Temperature: 12°C
- Conditions: Cloudy
- Humidity: 70%
- Wind: 3.1 m/s

Paris has better weather today - it's warmer and drier than London.
```

---

## Units Configuration

### Query with Metric Units (Default)
```
Q: "What's the weather in London in metric?"
```
Response includes: °C, m/s, meters

### Query with Imperial Units
```
Q: "Weather in New York in Fahrenheit"
Q: "Give me weather in miles per hour"
```
Response includes: °F, mph, feet

---

## Error Handling

### Invalid Location
```
Q: "Weather in Fakecity123"

🤖 Agent: I couldn't find a location called "Fakecity123". 
Please check the spelling or try a different city name.
```

### API Key Issues
```
Q: "What's the weather outside?"

🤖 Agent: I'm unable to fetch weather data at the moment. 
Please check that the Weather API key is configured correctly.
```

### Network Issues
```
Q: "Tell me about London weather"

🤖 Agent: I had trouble connecting to the weather service. 
Please check your internet connection and try again.
```

---

## Tips & Tricks

### Location Formats
```
# City only (most common)
Q: "Weather in London"

# City and country
Q: "Weather in London, UK"

# City with zip code
Q: "Weather in 90210"  # Beverly Hills, CA
```

### Natural Language Variations
These all work the same:
```
Q: "Weather in London"
Q: "What's the weather in London?"
Q: "How's the weather in London?"
Q: "Tell me about London's weather"
Q: "Current conditions in London"
Q: "Is it raining in London?"
```

### Multi-Location Queries
```
Q: "Compare weather in London, Paris, and Berlin"
Q: "What's the forecast for NYC and LA?"
Q: "Check weather in: Tokyo, Seoul, Bangkok"
```

---

## Keyboard Shortcuts

| Command | Action |
|---------|--------|
| `Ctrl+C` | Exit agent |
| `Ctrl+D` | Exit agent |
| Type `quit` | Exit agent |
| Type `exit` | Exit agent |

---

## Performance Tips

1. **Location Names**: Use official city names for best results
2. **Specific Requests**: Be specific (e.g., "forecast" vs "weather")
3. **Units**: Specify if you want metric or imperial
4. **Comparison**: Limit to 2-3 locations per query

---

## Output Colors & Symbols

| Symbol | Meaning |
|--------|---------|
| 🌤️ | Weather Agent header |
| 🙋 | Your question |
| 🤖 | Agent response |
| 👋 | Goodbye message |
| ❌ | Error |
| ✓ | Success |

---

## Session Management

### Starting Fresh Session
```bash
bash start-dev.sh
```

### Clearing Terminal
```bash
Type: clear
Or: Ctrl+L
```

### Exit Agent
```bash
Type: quit
Or: Type: exit
Or: Ctrl+C
```

---

## Common Use Cases

### Morning Weather Check
```
Q: "What's the weather like outside today?"
Q: "Do I need an umbrella today?"
Q: "Should I wear a jacket?"
```

### Travel Planning
```
Q: "Compare weather in Barcelona and Athens"
Q: "Is it good weather for beach vacation in Cancun?"
Q: "What's the forecast for Tokyo next week?"
```

### Activity Planning
```
Q: "Is it good weather for hiking in Colorado?"
Q: "Can I go sailing in Miami today?"
Q: "Is it snowing in Denver?"
```

---

## Troubleshooting

### Agent Not Responding
```bash
# Solution: Restart the agent
bash start-dev.sh
```

### Query Takes Too Long
```bash
# Solution: Check internet connection
# The free API has rate limits: 1000 calls/day
```

### Unclear Response
```bash
# Solution: Be more specific
Bad: "What about weather?"
Good: "What's the current weather in London?"
```

---

**Last Updated:** February 2, 2026
