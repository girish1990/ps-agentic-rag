# Weather Agent - Quick Start (30 Seconds)

## 1️⃣ Get API Key (1 minute)

**OpenWeatherMap Free API:**
1. Visit: https://openweathermap.org/api
2. Sign up → Create API key
3. Copy your key

## 2️⃣ Configure Project (30 seconds)

```bash
cd stands-agentcore-weather-api

# Copy template
cp .env.example .env

# Edit .env with:
# - WEATHER_API_KEY=your-key-here
# - AWS_ACCESS_KEY_ID=xxx
# - AWS_SECRET_ACCESS_KEY=xxx
# - AWS_REGION=us-east-1
```

## 3️⃣ Verify Setup (30 seconds)

```bash
bash verify-setup.sh
```

Expected output: ✓ All checks passed!

## 4️⃣ Run Agent (30 seconds)

**Option A: Interactive CLI**
```bash
bash start-dev.sh
```

Then ask: `"What's the weather in London?"`

**Option B: REST API**
```bash
bash start-api.sh
```

Then test:
```bash
curl http://localhost:8000/health
curl http://localhost:8000/weather/London
```

---

## Next Steps

📖 **Read**: [SETUP_GUIDE.md](SETUP_GUIDE.md) for detailed instructions
🚀 **Deploy**: [DEPLOYMENT_CHECKLIST.md](DEPLOYMENT_CHECKLIST.md) for AWS
📚 **Explore**: [README.md](README.md) for complete documentation
🔌 **API**: [API_REFERENCE.md](API_REFERENCE.md) for endpoints
⌨️ **CLI**: [CLI_REFERENCE.md](CLI_REFERENCE.md) for examples

---

## Example Queries

```
"What's the weather in Paris?"
"5-day forecast for Tokyo?"
"Compare NYC and LA weather"
"Is it raining in Berlin?"
```

---

## Architecture

```
You  →  Agent  →  AWS Bedrock (Claude)  →  Weather API
     ↑                                         ↓
     ←─────── Intelligent Response ──────────←
```

---

**That's it! 🎉 You're ready to use the Weather Agent!**
