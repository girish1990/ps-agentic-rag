import psycopg2

conn = psycopg2.connect(
    host="127.0.0.1", port=5433, 
    database="vectors_db", user="admin", password="password123"
)
cur = conn.cursor()

# Get total count
cur.execute("SELECT COUNT(*) FROM knowledge_base;")
count = cur.fetchone()[0]
print(f"📊 Total chunks in DB: {count}")

# Print first 3 chunks with a preview
cur.execute("SELECT id, content FROM knowledge_base LIMIT 3;")
rows = cur.fetchall()

print("\n🔍 Preview of first 3 chunks:")
for row in rows:
    print(f"[{row[0]}] {row[1][:100]}...") # Shows first 100 chars