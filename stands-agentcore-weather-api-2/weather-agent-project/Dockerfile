# Use an official Python runtime as a parent image
FROM python:3.10-slim-buster

# Set the working directory in the container
WORKDIR /app

# Install any needed packages specified in requirements.txt
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the current directory contents into the container at /app
COPY . .

# Expose the port that the FastAPI application will run on
EXPOSE 8001

# Run the Uvicorn server
# The --host 0.0.0.0 is important for Docker containers to be accessible externally
CMD ["uvicorn", "agent:app", "--host", "0.0.0.0", "--port", "8001"]
