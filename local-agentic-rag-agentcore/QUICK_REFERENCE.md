# Quick Reference - Agent Core Setup Commands

## 🚀 Essential Commands

### Start Everything
```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/local-agentic-rag-agentcore

# Start database
podman-compose up -d

# Verify setup
bash verify-setup.sh

# Initialize database (if needed)
python init_db.py --host localhost --user admin --password password123 --database vectors_db --port 5433
```

### Ingest Data
```bash
# Ingest PDF documents (requires OpenAI API key working)
python ingest.py
```

### Run Agent
```bash
# Interactive agent - ask questions about documents
python agent.py
```

### Check Database
```bash
# Direct database connection
psql -h localhost -p 5433 -U admin -d vectors_db

# Query examples:
# SELECT COUNT(*) FROM knowledge_base;
# SELECT content FROM knowledge_base LIMIT 1;
```

---

## 🐳 Podman Container Management

```bash
# View running containers
podman ps

# View all containers (including stopped)
podman ps -a

# View logs
podman logs local-rag-db
podman logs local-rag-db -f  # Follow logs

# Start container
podman start local-rag-db

# Stop container
podman stop local-rag-db

# Restart container
podman restart local-rag-db

# Remove container
podman stop local-rag-db
podman rm local-rag-db

# View images
podman images

# Clean up unused resources
podman system prune
```

---

## 📊 Useful Queries

### PostgreSQL with psql
```bash
# Connect to database
psql -h localhost -p 5433 -U admin -d vectors_db

# Inside psql:
\dt                                    # List tables
\d knowledge_base                      # Table schema
SELECT COUNT(*) FROM knowledge_base;   # Row count
SELECT content FROM knowledge_base LIMIT 5;  # View samples
SELECT metadata FROM knowledge_base LIMIT 1; # View metadata
```

### Python Script for Database Checks
```python
import psycopg2

conn = psycopg2.connect(
    host="localhost", port=5433,
    database="vectors_db", user="admin", password="password123"
)
cur = conn.cursor()

# Check table exists
cur.execute("""
    SELECT EXISTS (
        SELECT 1 FROM information_schema.tables 
        WHERE table_name = 'knowledge_base'
    );
""")
print("Table exists:", cur.fetchone()[0])

# Count rows
cur.execute("SELECT COUNT(*) FROM knowledge_base;")
print("Rows in database:", cur.fetchone()[0])

cur.close()
conn.close()
```

---

## 🔧 Troubleshooting

### Database won't connect
```bash
# Check if container is running
podman ps | grep local-rag-db

# If not running, start it
podman start local-rag-db
sleep 5

# Check logs
podman logs local-rag-db

# Test connection
psql -h localhost -p 5433 -U admin -d vectors_db -c "SELECT 1;"
```

### OpenAI API connection issues
```bash
# Check API key
grep OPENAI_API_KEY .env | head -c 50

# Test OpenAI connection
python -c "from openai import OpenAI; c = OpenAI(); print(c.models.list())"

# If SSL error, try:
export PYTHONHTTPSVERIFY=0
python ingest.py
```

### Container name already in use
```bash
# Find and remove conflicting container
podman ps -a | grep local-rag-db
podman rm local-rag-db

# Or use different name in docker-compose.yaml
```

---

## 📈 Performance Monitoring

### Check Container Resource Usage
```bash
podman stats local-rag-db

# Kill container if needed
podman kill local-rag-db
```

### Database Query Performance
```sql
-- Check index usage
EXPLAIN ANALYZE 
SELECT content FROM knowledge_base 
ORDER BY embedding <=> '[0.1,0.2,0.3,...]'::vector 
LIMIT 5;

-- Get database size
SELECT pg_size_pretty(pg_database_size('vectors_db'));

-- Connection count
SELECT datname, usename, count(*) 
FROM pg_stat_activity 
GROUP BY datname, usename;
```

---

## 🚢 Deployment Checklist

- [ ] All prerequisites verified: `bash verify-setup.sh`
- [ ] Database running and accessible
- [ ] PDF ingestion works: `python ingest.py`
- [ ] Agent responds to queries: `python agent.py`
- [ ] AWS credentials configured: `aws sts get-caller-identity`
- [ ] Podman images built (if deploying): `podman build -t agentic-rag .`
- [ ] Ready for AWS deployment

---

## 📚 Documentation Files

| File | Purpose |
|------|---------|
| [PODMAN_SETUP_COMPLETE.md](PODMAN_SETUP_COMPLETE.md) | Complete setup guide |
| [aws/README.md](aws/README.md) | AWS deployment guide |
| [AWS_DEPLOYMENT_SETUP_COMPLETE.md](AWS_DEPLOYMENT_SETUP_COMPLETE.md) | AWS setup status |
| [README.md](README.md) | Project overview |

---

## 🆘 Need Help?

1. **Check logs first**: `podman logs local-rag-db`
2. **Verify connectivity**: `psql -h localhost -p 5433 -U admin`
3. **Test OpenAI key**: `grep OPENAI_API_KEY .env`
4. **Review setup guide**: `cat PODMAN_SETUP_COMPLETE.md`
