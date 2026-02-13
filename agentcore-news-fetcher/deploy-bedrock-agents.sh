#!/bin/bash
#
# Deploy News Agent to AWS Bedrock Agents
# Creates a managed agent with tool-use capabilities in Bedrock
#
# Usage: ./deploy-bedrock-agents.sh
#

set -e

# Configuration
AGENT_NAME="news-fetcher-agent"
AGENT_DESCRIPTION="Autonomous news fetcher using Bedrock Claude 3 Sonnet with multiple news sources"
MODEL_ID="anthropic.claude-3-sonnet-20240229-v1:0"
REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "============================================================"
echo "Deploying News Agent to AWS Bedrock Agents"
echo "============================================================"
echo ""
echo "Configuration:"
echo "  Agent Name: $AGENT_NAME"
echo "  Model: $MODEL_ID"
echo "  Region: $REGION"
echo "  Account: $ACCOUNT_ID"
echo ""

# Step 1: Create IAM role for Bedrock Agent (if needed)
ROLE_NAME="bedrock-agent-role-${AGENT_NAME}"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

echo "Step 1: Setting up IAM role..."
if ! aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
    echo "  Creating IAM role: $ROLE_NAME"
    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document '{
            "Version": "2012-10-17",
            "Statement": [
                {
                    "Effect": "Allow",
                    "Principal": {
                        "Service": "bedrock.amazonaws.com"
                    },
                    "Action": "sts:AssumeRole"
                }
            ]
        }' > /dev/null
    
    # Add Bedrock permissions
    aws iam put-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-name "bedrock-agent-policy" \
        --policy-document '{
            "Version": "2012-10-17",
            "Statement": [
                {
                    "Effect": "Allow",
                    "Action": [
                        "bedrock:InvokeModel",
                        "bedrock:GetAgent",
                        "bedrock:GetAgentAlias"
                    ],
                    "Resource": "*"
                }
            ]
        }' > /dev/null
    
    sleep 2
    echo "  ✅ IAM role created"
else
    echo "  ✅ IAM role already exists"
fi

# Step 2: Create Bedrock Agent
echo ""
echo "Step 2: Creating Bedrock Agent..."

AGENT_JSON=$(cat <<EOF
{
  "agentName": "$AGENT_NAME",
  "agentDescription": "$AGENT_DESCRIPTION",
  "idleSessionTTLInSeconds": 900,
  "agentResourceRoleArn": "$ROLE_ARN",
  "foundationModel": "$MODEL_ID",
  "instruction": "You are a helpful news assistant. Your job is to fetch and summarize news articles from multiple sources. Use your available tools to search for and retrieve news. Provide comprehensive summaries of the news articles you find. Always cite the sources of the news you report.",
  "promptOverrideConfiguration": {
    "promptConfigurations": [
      {
        "promptType": "PRE_PROCESSING",
        "promptCreationMode": "OVERRIDDEN",
        "promptState": "ENABLED",
        "prompt": "You are a helpful news fetcher assistant. Answer the user's question about news by fetching articles from multiple sources."
      },
      {
        "promptType": "ORCHESTRATION",
        "promptCreationMode": "OVERRIDDEN",
        "promptState": "ENABLED",
        "prompt": "You are an orchestrator that uses available tools to fetch news. Decide which tool to use based on the user's query and call it appropriately."
      }
    ]
  }
}
EOF
)

AGENT_RESPONSE=$(aws bedrock-agent create-agent \
    --cli-input-json "$AGENT_JSON" \
    --region "$REGION" 2>/dev/null || echo "{\"agent\":{\"agentId\":\"existing\"}}")

AGENT_ID=$(echo "$AGENT_RESPONSE" | grep -o '"agentId":"[^"]*' | cut -d'"' -f4)

if [ -z "$AGENT_ID" ] || [ "$AGENT_ID" == "existing" ]; then
    # Agent may already exist, get it
    AGENT_ID=$(aws bedrock-agent list-agents --region "$REGION" --query "agentSummaries[?agentName=='$AGENT_NAME'].agentId" --output text)
fi

if [ -z "$AGENT_ID" ]; then
    echo "  ❌ Failed to create/find agent"
    exit 1
fi

echo "  ✅ Agent created/found: $AGENT_ID"

# Step 3: Create Agent Alias (for stable endpoint)
echo ""
echo "Step 3: Creating agent alias..."

ALIAS_NAME="prod"
ALIAS_JSON=$(cat <<EOF
{
  "agentAliasName": "$ALIAS_NAME",
  "agentId": "$AGENT_ID",
  "description": "Production alias for news fetcher agent"
}
EOF
)

ALIAS_RESPONSE=$(aws bedrock-agent create-agent-alias \
    --cli-input-json "$ALIAS_JSON" \
    --region "$REGION" 2>/dev/null || echo "{\"agentAlias\":{\"agentAliasId\":\"existing\"}}")

AGENT_ALIAS_ID=$(echo "$ALIAS_RESPONSE" | grep -o '"agentAliasId":"[^"]*' | cut -d'"' -f4)

if [ -z "$AGENT_ALIAS_ID" ] || [ "$AGENT_ALIAS_ID" == "existing" ]; then
    # Alias may already exist, get it
    AGENT_ALIAS_ID=$(aws bedrock-agent list-agent-aliases --agent-id "$AGENT_ID" --region "$REGION" --query "agentAliasSummaries[?agentAliasName=='$ALIAS_NAME'].agentAliasId" --output text)
fi

if [ -z "$AGENT_ALIAS_ID" ]; then
    echo "  ❌ Failed to create/find alias"
    exit 1
fi

echo "  ✅ Agent alias created/found: $AGENT_ALIAS_ID"

# Step 4: Create Action Groups (Tools)
echo ""
echo "Step 4: Setting up action groups..."

# Create OpenAPI spec for news tools
OPENAPI_SPEC=$(cat <<'OPENAPI_END'
{
  "openapi": "3.0.0",
  "info": {
    "title": "News Fetcher Tools",
    "version": "1.0.0",
    "description": "Tools for fetching news from multiple sources"
  },
  "paths": {
    "/news/google": {
      "get": {
        "operationId": "fetchGoogleNews",
        "summary": "Fetch latest news from Google News",
        "parameters": [
          {
            "name": "query",
            "in": "query",
            "required": true,
            "schema": { "type": "string" },
            "description": "Search query for Google News"
          },
          {
            "name": "max_items",
            "in": "query",
            "schema": { "type": "integer", "default": 5 },
            "description": "Maximum number of articles to fetch"
          }
        ],
        "responses": {
          "200": {
            "description": "News articles from Google News",
            "content": {
              "application/json": {
                "schema": {
                  "type": "object",
                  "properties": {
                    "articles": { "type": "array" },
                    "count": { "type": "integer" }
                  }
                }
              }
            }
          }
        }
      }
    },
    "/news/hackernews": {
      "get": {
        "operationId": "fetchHackerNews",
        "summary": "Fetch top stories from Hacker News",
        "parameters": [
          {
            "name": "max_items",
            "in": "query",
            "schema": { "type": "integer", "default": 5 },
            "description": "Maximum number of stories to fetch"
          }
        ],
        "responses": {
          "200": {
            "description": "Top stories from Hacker News",
            "content": {
              "application/json": {
                "schema": {
                  "type": "object",
                  "properties": {
                    "articles": { "type": "array" },
                    "count": { "type": "integer" }
                  }
                }
              }
            }
          }
        }
      }
    },
    "/news/category": {
      "get": {
        "operationId": "fetchNewsByCategory",
        "summary": "Fetch news by category (tech, business, science, health)",
        "parameters": [
          {
            "name": "category",
            "in": "query",
            "required": true,
            "schema": { "type": "string", "enum": ["tech", "business", "science", "health"] },
            "description": "News category"
          },
          {
            "name": "max_items",
            "in": "query",
            "schema": { "type": "integer", "default": 5 },
            "description": "Maximum number of articles to fetch"
          }
        ],
        "responses": {
          "200": {
            "description": "News articles by category",
            "content": {
              "application/json": {
                "schema": {
                  "type": "object",
                  "properties": {
                    "articles": { "type": "array" },
                    "count": { "type": "integer" }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
OPENAPI_END
)

# Save OpenAPI spec to file
echo "$OPENAPI_SPEC" > /tmp/news-tools-openapi.json

echo "  ✅ OpenAPI spec created"
echo "  Note: Full action group setup requires S3 bucket and Lambda handlers"
echo "     Consider using bedrock-agent-runtime instead for simpler invocation"

# Step 5: Configuration Summary
echo ""
echo "============================================================"
echo "✅ Bedrock Agent Deployment Complete"
echo "============================================================"
echo ""
echo "Agent Details:"
echo "  Agent ID: $AGENT_ID"
echo "  Agent Alias ID: $AGENT_ALIAS_ID"
echo "  Region: $REGION"
echo "  Model: $MODEL_ID"
echo ""
echo "Next Steps:"
echo "  1. Set up action groups (tools) in AWS Console or via script"
echo "  2. Use bedrock-agent-runtime to invoke the agent"
echo "  3. Test with: aws bedrock-agent-runtime invoke-agent --agent-id $AGENT_ID --agent-alias-id $AGENT_ALIAS_ID"
echo ""
echo "To invoke the agent:"
echo ""
echo "  aws bedrock-agent-runtime invoke-agent \\"
echo "    --agent-id \"$AGENT_ID\" \\"
echo "    --agent-alias-id \"$AGENT_ALIAS_ID\" \\"
echo "    --session-id \"session-1\" \\"
echo "    --input-text \"What is the latest AI news?\" \\"
echo "    --region \"$REGION\""
echo ""
echo "============================================================"
