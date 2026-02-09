# Weather Agent - AgentCore Bedrock Stack 🌤️

**Project Status:** ✅ Ready for Development & Deployment  
**Last Updated:** February 2, 2026  
**Version:** 1.0.0

## Overview

A production-ready AI weather agent that uses **AWS Bedrock** with Claude AI and **Strands AgentCore** framework to provide intelligent weather queries. The agent can fetch real-time weather data from OpenWeatherMap API and analyze it using Claude's natural language capabilities.

### Key Features
- ✅ Real-time weather data integration (OpenWeatherMap)
- ✅ Multi-location weather forecasting
- ✅ Weather comparison between locations
- ✅ AWS Bedrock integration with Claude AI
- ✅ REST API for programmatic access
- ✅ Interactive CLI for real-time queries
- ✅ Production deployment on AWS ECS/Fargate
- ✅ CloudFormation infrastructure as code
- ✅ Comprehensive error handling and logging

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   User Interfaces                           │
├──────────────────┬──────────────────┬──────────────────────┤
│   CLI Agent      │   REST API       │   AWS Console        │
│   (agent.py)     │   (api_server.py)│                      │
└────────┬─────────┴────────┬─────────┴──────────────────────┘
         │                  │
         └──────────────────┼──────────────────┐
                           │                  │
                    ┌──────▼──────┐    ┌──────▼──────────┐
                    │   Strands   │    │   FastAPI      │
                    │  AgentCore  │    │   Server       │
                    └──────┬──────┘    └─────────────────┘
                           │
              ┌────────────┴────────────┐
              │                         │
         ┌────▼────┐            ┌──────▼─────┐
         │  AWS    │            │ OpenWeather│
         │ Bedrock │            │    API     │
         │  Claude │            │            │
         └─────────┘            └────────────┘
```

## Quick Start (5 minutes)

### 1. Prerequisites
```bash
# Check Python version (3.11+)
python3 --version

# Check AWS CLI
aws --version

# Check Podman/Docker (optional)
podman --version
```

### 2. Setup
```bash
# Clone or navigate to project
cd stands-agentcore-weather-api

# Create .env from template
cp .env.example .env

# Update .env with your credentials
# - WEATHER_API_KEY (from https://openweathermap.org/api)
# - AWS_ACCESS_KEY_ID
# - AWS_SECRET_ACCESS_KEY
# - AWS_REGION (default: us-east-1)
```

### 3. Start Agent
```bash
# Run verification
bash verify-setup.sh

# Start interactive agent
bash start-dev.sh
```

### 4. Test the Agent
```
🤖 Agent: Thinking...
You: What is the weather in London?
🤖 Agent: The weather in London, GB is currently Rainy with a temperature of 8°C, 
           feels like 6°C. Humidity is 85% and wind speed is 4.2 m/s.
```

## Project Structure

```
stands-agentcore-weather-api/
├── agent.py                      # Main CLI agent (Strands + Bedrock)
├── api_server.py                 # FastAPI REST server
├── requirements.txt              # Python dependencies
├── .env.example                  # Configuration template
│
├── start-dev.sh                  # Start interactive agent
├── start-api.sh                  # Start REST API server
├── verify-setup.sh               # Verify prerequisites
│
├── aws/                          # AWS deployment files
│   ├── Dockerfile                # Container image definition
│   ├── deploy.sh                 # Deployment orchestration
│   ├── cloudformation-template.yaml  # Infrastructure as Code
│   └── ecs-task-definition.json  # ECS task configuration
│
└── README.md                     # This file
```

## Configuration

### Environment Variables (.env)

```bash
# AWS Configuration
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your-access-key-here
AWS_SECRET_ACCESS_KEY=your-secret-key-here

# Bedrock Configuration
BEDROCK_MODEL_ID=anthropic.claude-3-sonnet-20240229-v1:0

# Weather API Configuration
WEATHER_API_KEY=your-openweathermap-api-key-here
WEATHER_API_BASE_URL=https://api.openweathermap.org/data/2.5

# Optional: Debug mode
DEBUG=false
```

### Getting API Keys

#### OpenWeatherMap API (Free)
1. Visit: https://openweathermap.org/api
2. Sign up for a free account
3. Create an API key
4. Copy to WEATHER_API_KEY in .env

#### AWS Credentials
```bash
# Configure AWS CLI
aws configure

# Verify access
aws sts get-caller-identity
```

#### Bedrock Access
Ensure your AWS account has Bedrock access:
```bash
# Test Bedrock
aws bedrock list-foundation-models --region us-east-1
```

## Usage Guide

### CLI Agent (Interactive)

```bash
# Start the agent
bash start-dev.sh

# Example queries:
# - "What is the weather in Tokyo?"
# - "Give me the 5-day forecast for Paris"
# - "Compare weather between New York and London"
# - "Is it raining in Berlin?"
# - "What's the temperature in Sydney?"
```

### REST API Server

```bash
# Start API server
bash start-api.sh

# Server runs on http://localhost:8000
# Swagger docs: http://localhost:8000/docs
```

#### API Endpoints

**1. Health Check**
```bash
curl http://localhost:8000/health
```

**2. Query Agent (Natural Language)**
```bash
curl -X POST http://localhost:8000/query \
  -H "Content-Type: application/json" \
  -d '{
    "query": "What is the weather in London?",
    "units": "metric"
  }'
```

**3. Get Current Weather (Direct)**
```bash
# Get weather for a location
curl http://localhost:8000/weather/London?units=metric

# Response:
{
  "location": "London, GB",
  "temperature": 8.5,
  "description": "Rainy",
  "humidity": 85,
  "wind_speed": 4.2,
  "units": "metric"
}
```

**4. Get Forecast (Direct)**
```bash
curl http://localhost:8000/forecast/Paris?units=metric

# Returns 5-day forecast in 3-hour intervals
```

### Using Agent Tools

The agent has access to three main tools:

#### 1. get_current_weather()
```python
# Gets current weather for a location
location: str          # City name or "city,country"
units: str = "metric"  # "metric" or "imperial"
```

#### 2. get_weather_forecast()
```python
# Gets 5-day forecast for a location
location: str
units: str = "metric"
```

#### 3. compare_weather()
```python
# Compares weather between two locations
location1: str
location2: str
units: str = "metric"
```

## Deployment

### Local Development

```bash
# 1. Verify setup
bash verify-setup.sh

# 2. Start agent
bash start-dev.sh
```

### AWS Deployment

#### Step 1: Build Docker Image
```bash
cd aws
docker build -t weather-agent:latest .
```

#### Step 2: Deploy to AWS
```bash
bash deploy.sh dev us-east-1
```

The deployment script will:
1. ✅ Create ECR repository
2. ✅ Build and push Docker image
3. ✅ Store API keys in Secrets Manager
4. ✅ Deploy CloudFormation stack
5. ✅ Create ECS cluster and service
6. ✅ Configure load balancer

#### Step 3: Access Deployed Service
```bash
# Get the load balancer URL
aws cloudformation describe-stacks \
  --stack-name weather-agent-dev \
  --query 'Stacks[0].Outputs' \
  --region us-east-1

# Query the API
curl http://<LoadBalancerURL>/health
```

### Monitoring & Logs

```bash
# View logs in CloudWatch
aws logs tail /ecs/weather-agent-dev --follow --region us-east-1

# Check ECS service status
aws ecs describe-services \
  --cluster weather-agent-dev \
  --services weather-agent-dev \
  --region us-east-1

# View running tasks
aws ecs list-tasks \
  --cluster weather-agent-dev \
  --region us-east-1
```

## Development Guide

### Project Dependencies

```
strands-agents          # AgentCore framework
strands-agents-tools    # Tool definitions
boto3                   # AWS SDK
requests                # HTTP client for weather API
python-dotenv          # Environment variables
pydantic               # Data validation
fastapi                # REST API framework
uvicorn                # ASGI server
```

### Adding New Tools

1. Define the tool function with @tool decorator:
```python
from strands import tool

@tool
def my_weather_tool(location: str) -> str:
    """Tool description"""
    # Implementation
    return result
```

2. Add to agent initialization:
```python
weather_agent = Agent(
    tools=[get_current_weather, get_weather_forecast, compare_weather, my_weather_tool],
    # ...
)
```

### Error Handling

The agent includes comprehensive error handling:
- API connection errors
- Invalid location names
- Rate limiting
- Missing credentials
- Bedrock access issues

Errors are logged and returned as JSON:
```json
{
  "error": "Failed to fetch weather: Connection timeout"
}
```

## Common Commands

```bash
# Verify setup
bash verify-setup.sh

# Start development agent
bash start-dev.sh

# Start API server
bash start-api.sh

# Deploy to AWS
bash aws/deploy.sh dev us-east-1

# View CloudWatch logs
aws logs tail /ecs/weather-agent-dev --follow

# List ECS tasks
aws ecs list-tasks --cluster weather-agent-dev

# Scale service
aws ecs update-service \
  --cluster weather-agent-dev \
  --service weather-agent-dev \
  --desired-count 3
```

## Troubleshooting

### Issue: API Key Not Found
```
Solution: Check .env file has WEATHER_API_KEY=<your-key>
```

### Issue: AWS Credentials Error
```bash
# Reconfigure AWS
aws configure

# Verify credentials
aws sts get-caller-identity
```

### Issue: Bedrock Access Denied
```bash
# Check Bedrock availability in your region
aws bedrock list-foundation-models --region us-east-1

# Ensure IAM permissions for bedrock:InvokeModel
```

### Issue: Docker Build Fails
```bash
# Check Docker is running
docker ps

# Or use Podman
podman build -t weather-agent:latest aws/
```

## Architecture Deep Dive

### Agent Flow

```
1. User Query
   ↓
2. Strands AgentCore receives query
   ↓
3. Claude (via Bedrock) analyzes query
   ↓
4. Determines which tools to use
   ├─ get_current_weather
   ├─ get_weather_forecast
   └─ compare_weather
   ↓
5. Tools fetch from OpenWeatherMap API
   ↓
6. Claude synthesizes response
   ↓
7. Response returned to user
```

### AWS Infrastructure

- **Compute**: ECS Fargate (serverless containers)
- **Load Balancing**: Application Load Balancer
- **Logging**: CloudWatch Logs
- **Secrets**: Secrets Manager
- **AI**: Bedrock (Claude model)
- **IaC**: CloudFormation

## Best Practices

1. **Security**
   - Never commit .env file
   - Use Secrets Manager for credentials
   - Implement API rate limiting
   - Use VPC security groups

2. **Performance**
   - Cache weather data when possible
   - Implement request timeouts (10s)
   - Use async operations
   - Monitor API rate limits

3. **Monitoring**
   - Enable CloudWatch Container Insights
   - Set up alarms for task failures
   - Monitor Bedrock API usage
   - Track weather API errors

4. **Cost Optimization**
   - Use Bedrock on-demand pricing
   - Set CloudWatch retention (30 days)
   - Use auto-scaling for variable load
   - Implement caching strategies

## Cost Estimation

### Monthly Costs (Estimate)

| Component | Cost |
|-----------|------|
| Bedrock (2000 requests/month) | $2-5 |
| ECS Fargate (1 task, 24/7) | $8-12 |
| Load Balancer | $16 |
| CloudWatch | $5 |
| Data Transfer | $1-3 |
| **Total** | **~$30-40/month** |

*Costs vary by region and usage patterns*

## Support & Resources

- **Strands AgentCore**: https://github.com/Strands-Systems/strands-agents
- **AWS Bedrock**: https://aws.amazon.com/bedrock/
- **OpenWeatherMap**: https://openweathermap.org/api
- **AWS ECS**: https://docs.aws.amazon.com/ecs/

## License

MIT License - See LICENSE file for details

## Version History

### v1.0.0 (February 2, 2026)
- Initial release
- CLI agent implementation
- REST API server
- AWS Bedrock integration
- CloudFormation deployment
- Weather API integration

---

**Last Updated:** February 2, 2026
