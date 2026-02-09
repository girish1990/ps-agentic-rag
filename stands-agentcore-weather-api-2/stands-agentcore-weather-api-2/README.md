# stands-agentcore-weather-api-2: AWS Agentcore Weather Assistant

This project implements an intelligent weather assistant designed to run on AWS Agentcore, leveraging AWS Bedrock models and the OpenWeatherMap API. It provides real-time weather information, forecasts, and comparative data for various locations, all accessible via a command-line interface or as an integrated tool for a larger AI agent system.

## Features

-   **Current Weather:** Get up-to-date weather conditions for any specified city.
-   **Weather Forecast:** Obtain 5-day weather forecasts to plan ahead.
-   **Weather Comparison:** Compare current weather conditions between two different locations.
-   **Bedrock Integration:** Seamlessly integrates with AWS Bedrock models (e.g., Claude) for natural language understanding and response generation.
-   **Agentcore Tool:** Designed as a tool for AWS Agentcore, allowing other AI agents to invoke its functionalities.
-   **CLI Interface:** Interactive command-line interface for direct human interaction and testing.
-   **Containerized (Podman/Docker):** Includes a `Dockerfile` for easy containerization and deployment.

## How it Works

The core of this project is `agent.py`, which defines a `WeatherAssistant` using the `strands` library. This agent exposes several tools that interact with the OpenWeatherMap API to fetch weather data. An AWS Bedrock model orchestrates these tools, deciding which one to call based on the user's natural language query.

### Weather Information Flow:
1.  **User Query:** A user asks a weather-related question (e.g., "What's the weather in London?").
2.  **Bedrock LLM:** An AWS Bedrock Large Language Model (LLM) receives the query.
3.  **Tool Selection:** The LLM, guided by the agent's system prompt, identifies the most appropriate tool (e.g., `get_current_weather`) from the available tools defined in `agent.py`.
4.  **Tool Execution:** The selected tool is executed with the necessary parameters (e.g., `location="London"`). The tool makes an HTTP request to the OpenWeatherMap API.
5.  **Data Processing:** The tool receives the API response, processes it, and returns a structured JSON string.
6.  **Response Generation:** The Bedrock LLM receives the tool's output and generates a human-friendly response to the user.

## Getting Started

Follow these steps to set up and run the weather agent locally.

### Prerequisites

-   Python 3.8+
-   `pip` (Python package installer)
-   An OpenWeatherMap API Key. You can get one by signing up at [OpenWeatherMap](https://openweathermap.org/api).
-   AWS Account with Bedrock access (if you plan to use Bedrock locally or deploy).
-   AWS CLI configured with credentials that have permissions to access Bedrock.
-   (Optional) Podman or Docker for building and managing containers.

### Local Setup

1.  **Navigate to the project directory:**
    ```bash
    cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/stands-agentcore-weather-api-2/stands-agentcore-weather-api-2/
    ```

2.  **Set up a Python Virtual Environment (Recommended):**
    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    ```

3.  **Install Dependencies:**
    ```bash
    pip install -r requirements.txt
    ```

4.  **Configure Environment Variables:**
    Copy the example environment file and update it with your API keys and AWS region:
    ```bash
    cp .env.example .env
    ```
    Open the newly created `.env` file and fill in the following:
    ```
    # OpenWeatherMap API Key
    WEATHER_API_KEY="YOUR_OPENWEATHERMAP_API_KEY"
    WEATHER_API_BASE_URL=https://api.openweathermap.org/data/2.5

    # AWS Configuration
    # Using AWS CLI configured credentials from ~/.aws/credentials
    AWS_REGION=us-east-1 # e.g., us-east-1, us-west-2
    AWS_ACCESS_KEY_ID=your-access-key-here # Only needed if not using ~/.aws/credentials
    AWS_SECRET_ACCESS_KEY=your-secret-key-here # Only needed if not using ~/.aws/credentials

    # Bedrock Configuration
    BEDROCK_MODEL_ID=anthropic.claude-3-sonnet-20240229-v1:0 # Or another Bedrock model ID
    ```
    **Important:** Ensure your AWS CLI is configured with valid credentials and the specified `AWS_REGION` has access to the `BEDROCK_MODEL_ID` you choose.

### Running the Agent Locally

Once set up, you can run the interactive CLI for the weather agent:

```bash
python agent.py
```

You will see an interactive prompt. Try asking:
-   `What is the current weather in New York?`
-   `Give me the forecast for London`
-   `Compare weather between Paris and Berlin`

### Example: How Weather Information is Fetched and Integrated

The `agent.py` file demonstrates how the `get_current_weather` tool is defined and used by the `WeatherAssistant` to interact with Bedrock.

```python
# From agent.py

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
        # ... (simplified for example) ...
        weather_info = {
            "location": f"{data.get('name')}, {data.get('sys', {}).get('country')}",
            "temperature": f"{data['main']['temp']}°{'C' if units == 'metric' else 'F'}",
            "description": data['weather'][0]['main'],
        }
        return json.dumps(weather_info, indent=2)
    except Exception as e:
        return json.dumps({"error": f"Failed to fetch weather: {str(e)}"})

# Later in agent.py, the agent is initialized with this tool
weather_agent = Agent(
    model=BedrockModel(
        model_id=os.getenv('BEDROCK_MODEL_ID', 'anthropic.claude-3-sonnet-20240229-v1:0'),
        client=bedrock_runtime
    ),
    tools=[get_current_weather, get_weather_forecast, compare_weather],
    system_prompt="""You are a helpful weather assistant...""",
    name="WeatherAssistant"
)

# The `main` function then uses `weather_agent.invoke_async(prompt=user_input)`
# to allow the Bedrock model to decide when and how to call these tools.
```
When `weather_agent.invoke_async` is called with a prompt like "What's the weather in London?", the Bedrock model (specified by `BEDROCK_MODEL_ID`) analyzes the prompt, realizes it needs current weather information, and then calls the `get_current_weather` tool with `location="London"`. The tool fetches the data, and the Bedrock model formats the tool's JSON output into a natural language response.

## Deployment to AWS Agentcore

This project is structured to be deployed as an AWS Agentcore agent, allowing your Bedrock models to leverage its capabilities. The deployment typically involves containerizing the application and deploying it to AWS infrastructure.

**Note:** The exact `strands` CLI commands may vary based on your `strands` library version and specific AWS setup. Refer to the official `strands` documentation for the most up-to-date deployment procedures.

Here's a general outline of the deployment steps:

1.  **Build Docker Image:**
    First, you need to build a Docker image of your agent. Navigate to the project root where `Dockerfile` (in the `aws/` directory) and `agent.py` reside.
    ```bash
    cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/stands-agentcore-weather-api-2/stands-agentcore-weather-api-2/
    # (Optional, if using a custom Dockerfile path)
    # docker build -t weather-agent:latest -f aws/Dockerfile .
    # Assuming Agentcore CLI handles Docker build internally, or uses a convention:
    ```
    **Using Agentcore CLI (Recommended for `strands` projects):**
    If your `strands` setup includes a deployment CLI, you would typically use commands like:
    ```bash
    # Example: Initialize Agentcore deployment settings (if not already done)
    # strands deploy init

    # Example: Build and push the Docker image to ECR and deploy to AWS Lambda
    # This command often handles building, ECR push, Lambda/Fargate creation,
    # API Gateway setup, and Bedrock agent registration.
    strands deploy agent --name WeatherAssistant --file agent.py --profile <your-aws-profile> --region <your-aws-region>
    ```
    Replace `<your-aws-profile>` and `<your-aws-region>` with your AWS credentials profile and the desired AWS region.

2.  **AWS Resource Provisioning:**
    The `strands deploy` command typically automates the following:
    *   **Amazon ECR:** Pushes the built Docker image to an Amazon Elastic Container Registry.
    *   **Compute Service:** Provisions an AWS Lambda function or an AWS Fargate service to host the containerized agent.
    *   **API Gateway:** Creates an Amazon API Gateway endpoint that exposes your agent's functionality, acting as the interface for Bedrock.

3.  **Bedrock Agent Registration:**
    The deployment process also registers your agent with AWS Bedrock. This involves:
    *   **OpenAPI Schema Generation:** Agentcore automatically generates an OpenAPI schema based on the `@tool` definitions in your `agent.py`. This schema describes your agent's capabilities (e.g., `get_current_weather`, `get_weather_forecast`).
    *   **Bedrock Agent Creation/Update:** This schema and your agent's configuration (like the system prompt) are used to create or update an "Agent" resource within AWS Bedrock.

4.  **Interaction via Bedrock:**
    Once deployed and registered:
    *   Your Bedrock models (e.g., Claude) can now be configured to use this "WeatherAssistant" agent as a tool.
    *   When a user interacts with the Bedrock model and asks a weather-related question, the Bedrock LLM will orchestrate the call to your deployed agent via the API Gateway endpoint.
    *   The agent executes the appropriate tool and returns the result, which the Bedrock LLM then uses to formulate its final response to the user.

**Important Considerations:**

*   **AWS Permissions:** Ensure your AWS credentials have sufficient permissions to create and manage ECR repositories, Lambda functions (or Fargate services), API Gateway endpoints, and Bedrock Agents.
*   **Cost:** Be mindful of AWS costs associated with running Lambda/Fargate, API Gateway, and Bedrock usage.
*   **Environment Variables:** Environment variables (like `WEATHER_API_KEY`) need to be securely configured in your deployed AWS environment (e.g., as Lambda environment variables or AWS Secrets Manager).

## Troubleshooting

-   **`WEATHER_API_KEY not configured` error:** Ensure your `.env` file exists and `WEATHER_API_KEY` is correctly set.
-   **AWS Credentials Error:** Verify your AWS CLI is configured and has permissions for Bedrock. Check `AWS_REGION` in `.env`.
-   **`module 'requests' has no attribute 'get'` or similar:** Ensure you have activated your virtual environment (`source .venv/bin/activate`) and installed all dependencies (`pip install -r requirements.txt`).

---
