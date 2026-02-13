"""
News Fetcher Agent using AWS Bedrock
Uses AgentCore patterns for AWS deployment
"""

import json
import os
import sys
import logging
from typing import Any

import boto3

from agent_tool import TOOLS, process_tool_call

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
)
logger = logging.getLogger(__name__)


class NewsAgent:
    """
    News Fetcher Agent powered by AWS Bedrock
    """

    def __init__(self, model_id: str = "anthropic.claude-3-sonnet-20240229-v1:0"):
        """
        Initialize the News Agent
        
        Args:
            model_id: Bedrock model ID to use
        """
        self.model_id = model_id
        self.bedrock_client = boto3.client("bedrock-runtime", region_name="us-east-1")
        self.model_name = model_id.split(".")[-1]
        logger.info(f"Initialized NewsAgent with model: {self.model_id}")

    def run(self, user_message: str, max_iterations: int = 10) -> dict:
        """
        Run the agent with a user message
        
        Args:
            user_message: User's request
            max_iterations: Maximum iterations for tool calls
            
        Returns:
            Final response from the agent
        """
        logger.info(f"Starting agent run with message: {user_message}")
        
        messages = [
            {
                "role": "user",
                "content": user_message,
            }
        ]

        system_prompt = """You are a helpful news fetcher agent. Your job is to help users find and summarize the latest news from various sources.

You have access to tools to fetch news from:
- Google News (for trending topics)
- Hacker News (for tech news)
- Custom RSS feeds
- News by category

When users ask for news, use these tools to fetch relevant articles and provide a helpful summary.

Always provide:
1. The news articles found
2. A brief summary of what's trending
3. The sources of the articles

Be concise and organize the information clearly."""

        iteration = 0
        while iteration < max_iterations:
            iteration += 1
            logger.info(f"Iteration {iteration}")

            # Call Bedrock API
            # Note: anthropic_version must be empty string "" for Bedrock's InvokeModel
            # with Claude 3 models when using tools. Dates like "2023-06-01" are invalid.
            response = self.bedrock_client.invoke_model(
                modelId=self.model_id,
                contentType="application/json",
                accept="application/json",
                body=json.dumps(
                    {
                        "anthropic_version": "",
                        "max_tokens": 4096,
                        "system": system_prompt,
                        "tools": TOOLS,
                        "messages": messages,
                    }
                ),
            )

            # Parse response
            response_body = json.loads(response.get("body").read().decode("utf-8"))
            logger.debug(f"Bedrock response: {json.dumps(response_body, indent=2)}")

            # Check if we're done
            if response_body.get("stop_reason") == "end_turn":
                # Extract final text response
                final_response = ""
                for content_block in response_body.get("content", []):
                    if content_block.get("type") == "text":
                        final_response = content_block.get("text", "")
                        break

                logger.info(f"Agent completed. Final response: {final_response[:100]}...")
                return {
                    "status": "success",
                    "response": final_response,
                    "iterations": iteration,
                }

            # Process tool calls
            tool_results = []
            assistant_content = response_body.get("content", [])

            for content_block in assistant_content:
                if content_block.get("type") == "tool_use":
                    tool_use = content_block
                    tool_name = tool_use.get("name")
                    tool_input = tool_use.get("input", {})
                    tool_use_id = tool_use.get("id")

                    logger.info(
                        f"Tool use requested: {tool_name} with input: {json.dumps(tool_input)}"
                    )

                    # Execute tool
                    tool_result = process_tool_call(tool_name, tool_input)
                    logger.info(f"Tool result: {json.dumps(tool_result, indent=2)[:200]}...")

                    tool_results.append(
                        {
                            "type": "tool_result",
                            "tool_use_id": tool_use_id,
                            "content": json.dumps(tool_result),
                        }
                    )

            # Add assistant response and tool results to messages
            messages.append({"role": "assistant", "content": assistant_content})
            if tool_results:
                messages.append({"role": "user", "content": tool_results})

        logger.warning(f"Max iterations ({max_iterations}) reached")
        return {
            "status": "max_iterations",
            "error": f"Agent did not complete within {max_iterations} iterations",
        }


def lambda_handler(event: dict, context: Any) -> dict:
    """
    AWS Lambda handler for the News Agent (API Gateway PROXY integration)
    
    Args:
        event: Lambda event from API Gateway
        context: Lambda context
        
    Returns:
        Lambda response for API Gateway
    """
    try:
        logger.info(f"Lambda handler invoked")
        
        # Parse request body (API Gateway PROXY format)
        body = event.get("body", "")
        if isinstance(body, str) and body:
            try:
                request_body = json.loads(body)
            except json.JSONDecodeError:
                request_body = {}
        else:
            request_body = body if isinstance(body, dict) else {}
        
        # Extract message from request
        message = request_body.get("message") or event.get("message") or "Get me the latest news"
        max_iterations = request_body.get("max_iterations", 3)
        
        logger.info(f"Processing message: {message[:100]}...")
        
        # Run agent
        agent = NewsAgent()
        result = agent.run(message, max_iterations=max_iterations)
        
        # Return API Gateway PROXY response
        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps(result),
        }
    except Exception as e:
        logger.error(f"Error in lambda_handler: {str(e)}", exc_info=True)
        return {
            "statusCode": 500,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"status": "error", "error": str(e)}),
        }


if __name__ == "__main__":
    # LocalDev - run directly
    import sys
    
    # Example usage
    if len(sys.argv) > 1:
        message = " ".join(sys.argv[1:])
    else:
        message = "Get me the latest technology news and summarize what's trending"
    
    try:
        agent = NewsAgent()
        result = agent.run(message)
        print(json.dumps(result, indent=2))
    except Exception as e:
        logger.error(f"Error: {str(e)}", exc_info=True)
        sys.exit(1)
