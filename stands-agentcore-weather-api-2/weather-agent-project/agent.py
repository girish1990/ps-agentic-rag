import os
import json
import logging
from typing import Dict, Any
from dotenv import load_dotenv

import boto3
from fastapi import FastAPI, Request
from uvicorn import Config, Server

from tools.weather_tool import get_current_weather

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# AWS Bedrock Client
bedrock_runtime_client = boto3.client(
    service_name="bedrock-runtime",
    region_name=os.getenv("AWS_REGION", "us-east-1")
)

BEDROCK_MODEL_ID = os.getenv("BEDROCK_MODEL_ID", "anthropic.claude-3-sonnet-20240229-v1:0")

class WeatherAgent:
    def __init__(self, name: str = "WeatherAgent"):
        self.name = name
        self.history = []  # Simple history for context

    def get_tools(self) -> Dict[str, Any]:
        """Define the tools this agent can use."""
        return {
            "get_current_weather": get_current_weather
        }

    async def handle_message(self, message: str) -> str:
        logger.info(f"Received message: {message}")
        self.history.append({"role": "user", "content": message})

        # Example of how to use the tool directly if the message implies it
        if "weather in" in message.lower():
            location = message.lower().split("weather in", 1)[1].strip("?.").strip()
            if location:
                logger.info(f"Invoking get_current_weather for location: {location}")
                weather_info = self.get_tools()["get_current_weather"](location=location)
                response = f"Here's the weather for {location}: {weather_info}"
                self.history.append({"role": "assistant", "content": response})
                return response
            else:
                response = "Please specify a location to get the weather."
                self.history.append({"role": "assistant", "content": response})
                return response

        # If no tool is directly invoked, use Bedrock for general response
        try:
            # Prepare messages for Bedrock - FIXED FORMAT
            bedrock_messages = [
                {
                    "role": "user", 
                    "content": [
                        {
                            "type": "text",
                            "text": message
                        }
                    ]
                }
            ]

            # Anthropic Claude models expect a specific format
            body = json.dumps({
                "messages": bedrock_messages,
                "anthropic_version": "bedrock-2023-05-31",
                "max_tokens": 500
            })

            logger.info(f"Invoking Bedrock model {BEDROCK_MODEL_ID} with messages: {bedrock_messages}")
            response = bedrock_runtime_client.invoke_model(
                modelId=BEDROCK_MODEL_ID,
                contentType="application/json",
                accept="application/json",
                body=body
            )

            response_body = json.loads(response.get("body").read())
            assistant_response = response_body['content'][0]['text']
            logger.info(f"Bedrock response: {assistant_response}")

            self.history.append({"role": "assistant", "content": assistant_response})
            return assistant_response

        except Exception as e:
            logger.error(f"Error invoking Bedrock or processing message: {e}")
            error_response = f"Sorry, I encountered an error: {e}"
            self.history.append({"role": "assistant", "content": error_response})
            return error_response

# FastAPI Application for exposing the agent
app = FastAPI(
    title="Weather Agent API",
    description="An AI agent that can provide weather information using AWS Bedrock and local tools.",
    version="1.0.0",
)

weather_agent = WeatherAgent()

@app.post("/chat")
async def chat_with_agent(request: Request):
    data = await request.json()
    user_message = data.get("message")
    if not user_message:
        return {"error": "Message field is required."}

    agent_response = await weather_agent.handle_message(user_message)
    return {"response": agent_response}

@app.get("/health")
async def health_check():
    return {"status": "ok", "agent_name": weather_agent.name}