# gen-ai-lessons

Welcome to the workshop! In this guide, we will walk you through all that what you need to know to get the code running and understand what the code is doing.

Please go through the [pre-reads](pre-reads.md) before jumping into the actual code

## Environment Setup

For *one click* environment, use [Github Codespace](https://github.com/codespaces), and use the template - blank.

For *local* machine setup refer [local-setup.md](local-setup.md) 

## Running the lessons

1. Open [lesson_1.ipynb](lesson_1.ipynb)
2. Install all plugins that Codespace VSCode IDE ask you to install
3. Create a conda environment (python v3.11) to run the notebook in
4. Copy [.env.example](.env.example) to .env and add all the tokens in the right place
5. Run the notebook

### Lesson 1: Basic chunking and RAG (Retrieval-Augmentation-Generation)

Filename: [lesson_1.ipynb](lesson_1.ipynb)

In this lesson you will understand

- How to chunk data and store in vector db
- Use LLM to query information using the RAG

### Lesson 2: Basic multi-agent programing using CrewAI

Filename: [lesson_2.ipynb](lesson_2.ipynb)

In this lesson you will understand

- Understand how to build agent using CrewAI
- How agent can use tools
- How multiple agents orchestration works

### Lesson 3: Basic multi-agent programing using Langgraph

Filename: [lesson_3.ipynb](lesson_3.ipynb)

In this lesson you will understand

- Understand how to build multi-agent solution using Langgraph
- How agent use tools/functions to get the job done
- How multiple agents orchestration works

### Lesson 4: Baseline email assistant using Langgraph

Filename: [lesson_4.ipynb](lesson_4.ipynb)

This lesson builds an email assistant that:

- Classifies incoming messages (respond, ignore, notify)
- Drafts responses
- Schedules meetings

We'll start with a simple implementation - one that uses hard-coded rules to handle emails.

### Lesson 5: Email assistant with semantic memory using Langgraph

Filename: [lesson_5.ipynb](lesson_5.ipynb)

In this example we add **memory**.

### Lesson 6 - Email assistant with semantic + episodic memory using Langgraph

Filename: [lesson_6.ipynb](lesson_6.ipynb)

In this we'll add **human-in-the-loop** following the triage step to better refine the assistant's ability to classify emails.

### Lesson 7: Email assistant with semantic + episodic + procedural memory using Langgraph

Filename: [lesson_7.ipynb](lesson_7.ipynb)

In this we'll add **procedural memory** that allows the user to update instructions for using the calendar and email writing tools.