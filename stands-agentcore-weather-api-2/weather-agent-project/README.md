# Weather Agent Project

This project demonstrates how to build and deploy a simple AI agent using **Strands Agent**, powered by **AWS Bedrock**, and deployed to **AWS ECS Fargate** leveraging concepts from **Amazon Bedrock AgentCore**. It also illustrates the fundamental ideas behind an **Agent Registry**.

## 🚀 Overview

The "Weather Agent" is a basic AI agent that can respond to general queries using an AWS Bedrock Large Language Model (LLM) and can specifically fetch weather information for a given location using a custom tool. The agent is exposed via a FastAPI application and is designed for containerized deployment to AWS.

**Key Learnings:**

*   **Strands Agent:** Building AI agents with a Python SDK.
*   **AWS Bedrock:** Integrating with a powerful managed LLM service.
*   **Custom Tools:** Extending agent capabilities with specific functions.
*   **Containerization:** Packaging the agent using Docker/Podman.
*   **AWS Deployment:** Using CloudFormation and ECS Fargate for scalable deployment.
*   **Amazon Bedrock AgentCore Concepts:** Understanding the underlying AWS platform for agent operations.
*   **Agent Registry:** Conceptual understanding of making agents discoverable.

## 🌟 Key Technologies

*   **Strands Agent:** An open-source Python SDK for developing AI agents, emphasizing a model-driven approach and easy tool integration.
*   **AWS Bedrock:** A fully managed service that makes Foundation Models (FMs) from Amazon and leading AI startups available through an API. We use it here as the LLM backend for our agent.
*   **Amazon Bedrock AgentCore:** While not explicitly using the AgentCore service directly (as Strands Agents abstracts some deployment details), this project's deployment strategy aligns with the principles of deploying scalable, containerized agents that could be managed by AgentCore's runtime.
*   **Agent Registry:** A conceptual catalog where agents and their capabilities are registered for discovery and interaction. In this project, the `README.md` itself serves as a basic "registry entry" for our Weather Agent.
*   **FastAPI:** A modern, fast (high-performance) web framework for building APIs with Python 3.7+.
*   **Uvicorn:** An ASGI web server implementation for Python.
*   **Podman:** A daemonless container engine for developing, managing, and running OCI Containers on your Linux system. Used here for building and managing containers locally on macOS.
*   **AWS ECS Fargate:** A serverless compute engine for Amazon Elastic Container Service (ECS) that allows you to run containers without having to manage servers or clusters.
*   **AWS CloudFormation:** An AWS service that helps you model and set up your AWS resources so that you can spend less time managing those resources and more time focusing on your applications.

## 📁 Project Structure

```
weather-agent-project/
├── .env.example              # Example environment variables for AWS credentials and Bedrock model
├── requirements.txt          # Python dependencies
├── Dockerfile                # Dockerfile for containerizing the agent
├── agent.py                  # Core Strands Agent definition, Bedrock integration, and FastAPI app
├── start-api.sh              # Script to run the agent locally using uvicorn
├── tools/
│   └── weather_tool.py       # Custom tool to fetch (mock) weather data
└── aws/                      # AWS deployment scripts and templates
    ├── cloudformation-template.yaml  # CloudFormation template for AWS resources (ECR, ECS Cluster, IAM Role)
    ├── ecs-task-definition.json      # ECS Task Definition template
    └── deploy.sh                     # Script to build, push, and deploy to AWS
```

## 💻 Local Development Setup (MacBook M1 with Podman)

Follow these steps to set up and run the agent locally on your M1 Mac.

1.  **Navigate to Project Directory:**
    ```bash
    cd weather-agent-project
    ```

2.  **Create and Activate Python Virtual Environment:**
    It's highly recommended to use a virtual environment.
    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    ```

3.  **Install Python Dependencies:**
    ```bash
    pip install -r requirements.txt
    ```

4.  **Configure AWS Credentials:**
    You need AWS credentials with permissions to invoke Bedrock models (e.g., `bedrock:InvokeModel`, `bedrock:ListFoundationModels`) in the region you plan to use.

    *   **Option A: AWS CLI Configuration (Recommended)**
        If you have the AWS CLI installed, configure your credentials:
        ```bash
        aws configure
        ```
        Enter your `AWS Access Key ID`, `AWS Secret Access Key`, and `Default region name` (e.g., `us-east-1`). This stores credentials in `~/.aws/credentials` and `~/.aws/config`, which `boto3` automatically picks up.

    *   **Option B: Using `.env` file**
        Copy the `.env.example` file to `.env` and fill in your actual AWS credentials and desired Bedrock model ID.
        ```bash
        cp .env.example .env
        # Open .env with your editor and fill in details:
        # AWS_ACCESS_KEY_ID=YOUR_AWS_ACCESS_KEY_ID
        # AWS_SECRET_ACCESS_KEY=YOUR_AWS_SECRET_ACCESS_KEY
        # AWS_REGION=us-east-1
        # BEDROCK_MODEL_ID=anthropic.claude-3-sonnet-20240229-v1:0
        ```
        *Note: The `agent.py` loads `.env` variables if present. If you configure via `aws configure`, these environment variables are not strictly needed, but `AWS_REGION` and `BEDROCK_MODEL_ID` in `.env` will override the default in `agent.py`.*

5.  **Podman Setup:**
    Ensure Podman is installed and running on your M1 Mac.
    ```bash
    # Install Podman if you haven't already (using Homebrew)
    brew install podman

    # Initialize and start a Podman machine (a Linux VM where containers run)
    podman machine init --cpus 4 --memory 8192 --disk-size 50
    podman machine start

    # Verify Podman is working
    podman info
    ```

## 🏃‍♀️ Running the Agent Locally

Once the local setup is complete, you can run the agent API:

1.  **Start the API:**
    ```bash
    ./start-api.sh
    ```
    This will start the FastAPI application using Uvicorn, typically on `http://0.0.0.0:8001`.

2.  **Interact with the Agent:**
    You can use `curl` or a tool like Postman/Insomnia to send messages to the agent.

    *   **General Query (handled by Bedrock LLM):**
        ```bash
        curl -X POST http://localhost:8001/chat -H "Content-Type: application/json" -d '{"message": "Hello, how are you today?"}'
        ```

    *   **Weather Query (handled by custom tool):**
        ```bash
        curl -X POST http://localhost:8001/chat -H "Content-Type: application/json" -d '{"message": "What is the weather in San Francisco, CA?"}'
        ```
        ```bash
        curl -X POST http://localhost:8001/chat -H "Content-Type: application/json" -d '{"message": "Tell me about the weather in London, UK"}'
        ```
    The agent will respond with either a general message from Bedrock or a simulated weather report.

## 🚀 AWS Deployment

This section outlines how to deploy the Weather Agent to AWS ECS Fargate.

### Prerequisites for AWS Deployment

*   **AWS Account:** You need an active AWS account.
*   **AWS CLI:** Installed and configured with credentials that have permissions to create CloudFormation stacks, manage ECR, ECS, IAM, and access Bedrock.
*   **jq:** A lightweight and flexible command-line JSON processor. `brew install jq` on macOS.

### Deployment Steps

1.  **Ensure Bedrock Access:** Make sure your AWS account has access to the Bedrock models you intend to use (e.g., Claude 3 Sonnet). You might need to request access in the AWS console.

2.  **Modify `deploy.sh` for Networking:**
    Open `weather-agent-project/aws/deploy.sh`. You **MUST** replace the placeholder values for `subnets` and `securityGroups` with actual IDs from your AWS VPC.
    ```bash
    # Find this line in deploy.sh and update:
    --network-configuration "awsvpcConfiguration={subnets=[<YOUR_SUBNET_ID_1>,<YOUR_SUBNET_ID_2>],securityGroups=[<YOUR_SECURITY_GROUP_ID>],assignPublicIp=ENABLED}" 
    ```
    *   **`YOUR_SUBNET_ID_1`, `YOUR_SUBNET_ID_2`**: At least two private subnets (preferably in different Availability Zones) from your VPC where Fargate tasks can run. These subnets should have routes to a NAT Gateway if your agent needs internet access (e.g., for a real weather API).
    *   **`YOUR_SECURITY_GROUP_ID`**: A security group that allows inbound traffic on port `8000` from appropriate sources (e.g., your IP, a load balancer, or `0.0.0.0/0` for testing, but be cautious with `0.0.0.0/0` in production).

3.  **Run the Deployment Script:**
    Navigate to the `aws` directory and execute the deployment script:
    ```bash
    cd weather-agent-project/aws
    ./deploy.sh
    ```
    This script will:
    *   Create an ECR repository, an ECS Cluster, and necessary IAM roles via CloudFormation.
    *   Log Podman into ECR.
    *   Build the Docker image.
    *   Push the Docker image to your ECR repository.
    *   Register an ECS Task Definition with the pushed image and configured roles.
    *   Create or update an ECS Service to run your agent on Fargate.

4.  **Monitor Deployment:**
    You can monitor the CloudFormation stack creation and ECS service deployment in the AWS Console. Look for the stack named `WeatherAgent-Infrastructure-Stack` and the ECS service named `WeatherAgent-Service` in the `WeatherAgent-cluster`.

### Interacting with the Deployed Agent

Once deployed, the ECS Service will provision tasks. If you've assigned a public IP to your task (as in `deploy.sh`) and configured the security group correctly, you can find the public IP or DNS name of the running task in the ECS Console. You might also want to set up an Application Load Balancer (ALB) in front of your ECS Service for production use.

Assuming you have the public IP (`YOUR_TASK_PUBLIC_IP`):

*   **General Query:**
    ```bash
    curl -X POST http://YOUR_TASK_PUBLIC_IP:8000/chat -H "Content-Type: application/json" -d '{"message": "What is the capital of France?"}'
    ```
*   **Weather Query:**
    ```bash
    curl -X POST http://YOUR_TASK_PUBLIC_IP:8000/chat -H "Content-Type: application/json" -d '{"message": "What is the weather in New York, NY?"}'
    ```

## 📖 Agent Registry Concept in this Project

An Agent Registry acts as a central catalog for discovering and managing autonomous agents. In a more complex ecosystem, agents would register their capabilities, endpoints, and metadata with this registry, allowing other agents or applications to find and interact with them dynamically.

In this simple project:

*   **Manual Registration:** This `README.md` serves as a rudimentary "registry entry." It describes the `WeatherAgent`'s capabilities (`get_current_weather` tool, general LLM chat) and how to interact with it (API endpoints).
*   **Implicit Discovery (AWS):** When deployed to AWS ECS, the agent's service is discoverable within your AWS account and VPC. If integrated with an Application Load Balancer, it would gain a stable DNS endpoint, making it more easily discoverable by external applications.
*   **Metadata:** The agent's name (`WeatherAgent`), its description, version, and exposed endpoints (like `/chat`, `/health`) are its key metadata.

For a true Agent Registry, you would have a dedicated service (e.g., a database or a specialized AWS service like Amazon Bedrock AgentCore's own registry features) where agents programmatically publish their OpenAPI specifications or similar descriptions. This project lays the groundwork for understanding what such a registry would manage.

## 🧹 Clean Up

To avoid incurring unexpected AWS costs, remember to clean up the resources created by this project.

1.  **Delete the ECS Service:**
    ```bash
    aws ecs delete-service --cluster WeatherAgent-cluster --service WeatherAgent-Service --force --region YOUR_AWS_REGION
    ```
2.  **Delete the ECS Cluster:**
    ```bash
    aws ecs delete-cluster --cluster WeatherAgent-cluster --region YOUR_AWS_REGION
    ```
3.  **Delete the CloudFormation Stack:**
    ```bash
    aws cloudformation delete-stack --stack-name WeatherAgent-Infrastructure-Stack --region YOUR_AWS_REGION
    ```
    You may need to manually delete images from the ECR repository if the stack deletion fails due to non-empty repositories:
    ```bash
    aws ecr list-images --repository-name WeatherAgent-repository --region YOUR_AWS_REGION --query 'imageIds[*]' --output json | 
    jq -r '.[] | .imageTag + "@" + .imageDigest' | 
    xargs -t -I {} aws ecr batch-delete-image --repository-name WeatherAgent-repository --image-ids imageTag={} --region YOUR_AWS_REGION
    # Then retry:
    aws cloudformation delete-stack --stack-name WeatherAgent-Infrastructure-Stack --region YOUR_AWS_REGION
    ```
4.  **Remove local Docker images (optional):**
    ```bash
    podman rmi weatheragent-image:latest ECR_REPOSITORY_URI:latest
    ```
    Replace `ECR_REPOSITORY_URI` with the actual URI from the deployment output.
