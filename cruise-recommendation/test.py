from agent_opensearch import agent_response

print("🚀 Testing Agent with Detailed Logging\n")
print("=" * 80)

query = "Show me spring cruises with kids friendly excursions"
print(f"Query: {query}\n")

response = agent_response(query)
print(f"\n✅ Final Response:\n{response}\n")

print("=" * 80)
print("\n📝 Detailed logs written to: /tmp/hybrid_search.log")
print("View detailed logs with: cat /tmp/hybrid_search.log\n")