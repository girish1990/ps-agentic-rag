# OpenSearch Hybrid Search Deep Dive

## What is Hybrid Search?

Hybrid Search combines two complementary search techniques:

1. **BM25 Search** (Keyword/Full-Text Search)
   - Based on statistical analysis of term frequency
   - Great for exact matches and keywords
   - Fast and efficient
   - Weight: 40%

2. **Vector/Semantic Search** (Neural/AI-based Search)
   - Based on meaning and context
   - Great for synonyms and related concepts
   - Slower but more intelligent
   - Weight: 60%

---

## Real-World Example

### Scenario
You search for: **"cruises with water activities for kids"**

### What BM25 Does
```
Query Terms: ["cruises", "water", "activities", "kids"]

BM25 Scoring:
- Document A: "Royal Caribbean with water sports and kids club"
  → Matches: cruises ✓, water ✓, kids ✓ → Score: 8.5

- Document B: "Family adventure with aqua park and children's zone"  
  → Matches: cruises ✓, kids ✓ → Score: 6.2
  → Missing exact "water" and "activities"

RESULT: Document A wins (higher BM25 score)
```

### What Vector Search Does
```
Query Embedding: [0.234, -0.512, 0.891, ... (1536 dimensions)]

Vector Similarity (Cosine Distance):
- Document A embedding: [0.245, -0.520, 0.885, ...]
  → Cosine Similarity: 0.987

- Document B embedding: [0.231, -0.515, 0.893, ...]
  → Cosine Similarity: 0.985

RESULT: Document A wins (slightly higher similarity)
```

### Hybrid Search Result
```
Final Score = (0.4 × 8.5) + (0.6 × 0.987)
            = 3.4 + 0.592
            = 3.992 / 10.0 (normalized)

Returns: Document A + Document B (sorted by final score)
```

---

## Why Both Matter

### BM25-Only Problems
```
Query: "cruises with aqua park"

Search Term: "aqua park"
- Document: "Splash park with water slides" 
  → NO MATCH (because "splash park" ≠ "aqua park" lexically)
  → MISSED a highly relevant result!
```

### Vector-Only Problems
```
Query: "Royal Caribbean"

RoyalCaribbean Embedding ≈ Vacation Embedding ≈ General Cruises Embedding
- Returns many vacation-related documents
- Less precise for specific brand searches
- Returns too many false positives
```

### Hybrid Solution ✅
```
BM25 catches: Exact matches ("Royal Caribbean")
Vectors catch: Semantic matches ("aqua park" ≈ "splash park")
Combined: Best of both worlds!
```

---

## Architecture in Our Implementation

```
┌─────────────────────────────────────────────────────────────┐
│                    USER QUERY                               │
│         "spring cruises with kids friendly excursions"      │
└──────────────────────┬──────────────────────────────────────┘
                       │
        ┌──────────────┴──────────────┐
        │                             │
        ▼                             ▼
   ┌─────────────┐            ┌──────────────────┐
   │   OpenAI    │            │  OpenSearch      │
   │ Embeddings  │            │  Query Parser    │
   │             │            │                  │
   │ Input:      │            │ Extracts:        │
   │ "spring...  │            │ - Keywords       │
   │ excursions" │            │ - Filters        │
   │             │            │ - Season         │
   │ Output:     │            └──────────┬───────┘
   │ Vector      │                       │
   │ [0.23,      │            ┌──────────▼───────┐
   │  -0.51,     │            │ BM25 Search      │
   │  0.89...]   │            │ (Keyword Match)  │
   │ (1536 dims) │            │                  │
   └──────┬──────┘            │ Term Frequency   │
          │                   │ Analysis         │
          │                   │                  │
          │                   │ Results:         │
          │                   │ - Doc A: 8.5     │
          │                   │ - Doc B: 6.2     │
          │                   │ - Doc C: 5.1     │
          │                   └──────────┬───────┘
          │                              │
          └──────────────┬───────────────┘
                         │
                         ▼
            ┌─────────────────────────┐
            │  OpenSearch Index       │
            │  (Vector Storage)       │
            │                         │
            │  Vector Search:         │
            │  - HNSW Algorithm       │
            │  - Find top k=5 similar │
            │  - Docs with scores     │
            │    - Doc A: 0.987       │
            │    - Doc C: 0.956       │
            │    - Doc B: 0.934       │
            └──────────┬──────────────┘
                       │
                       ▼
            ┌──────────────────────────┐
            │   Score Fusion           │
            │                          │
            │ Combine Scores:          │
            │                          │
            │ Doc A:                   │
            │ (0.4 × 8.5) + (0.6 × 0.987)
            │ = 3.4 + 0.592 = 3.992    │
            │                          │
            │ Doc B:                   │
            │ (0.4 × 6.2) + (0.6 × 0.934)
            │ = 2.48 + 0.561 = 3.041   │
            │                          │
            │ Doc C:                   │
            │ (0.4 × 5.1) + (0.6 × 0.956)
            │ = 2.04 + 0.574 = 2.614   │
            └──────────┬───────────────┘
                       │
                       ▼
        ┌──────────────────────────┐
        │  Final Results (Ranked)  │
        │                          │
        │ 1. Doc A (3.992) ⭐⭐⭐⭐  │
        │ 2. Doc B (3.041) ⭐⭐⭐   │
        │ 3. Doc C (2.614) ⭐⭐    │
        └──────────┬───────────────┘
                   │
                   ▼
        ┌──────────────────────────┐
        │  Strands Agent           │
        │  (LLM Processing)        │
        │                          │
        │ - Format results         │
        │ - Add reasoning          │
        │ - Answer follow-ups      │
        │ - Personalize            │
        └──────────┬───────────────┘
                   │
                   ▼
            ┌────────────────┐
            │  User Response │
            │                │
            │  "Here are the │
            │   3 best      │
            │   spring      │
            │   cruises..." │
            └────────────────┘
```

---

## BM25 Algorithm Explanation

BM25 (Best Matching 25) is a probabilistic ranking function:

```
BM25_Score = Σ(IDF(term) × (f(term) × (k1 + 1)) / (f(term) + k1 × (1 - b + b × (|D| / avgdl))))

Where:
- IDF(term) = log((N - df + 0.5) / (df + 0.5))
- f(term) = term frequency in document
- |D| = document length
- avgdl = average document length
- k1 = 1.2 (controls term frequency impact)
- b = 0.75 (controls field length normalization)
- N = total documents
- df = documents containing term
```

### Simplified Example

Query: "kids excursions"

```
Document A: "Disney Magic with kids friendly excursions and activities"
- "kids": appears 1 time, weight: 2.0 (high IDF, medium tf)
- "excursions": appears 1 time, weight: 2.5 (high IDF, low df)
- Total BM25: 4.5

Document B: "Budget cruise kids kids kids clubs programs"
- "kids": appears 3 times, weight: 2.0 × 1.5 = 3.0 (high tf)
- "excursions": doesn't appear, weight: 0
- Total BM25: 3.0

Winner: Document A (more relevant - has both terms)
```

---

## Vector Search Algorithm (HNSW)

HNSW (Hierarchical Navigable Small World) is a graph-based nearest neighbor search:

```
Goal: Find k most similar vectors to query vector

Process:
1. Start at random point in highest layer
2. Search nearest neighbors in current layer
3. If query is closer to a neighbor, move there
4. Drop to lower layer and repeat
5. Return top k results

Benefits:
- Fast: O(log N) complexity
- Accurate: Maintains neighborhood structure
- Scalable: Works with millions of vectors

In OpenSearch:
- Dimension: 1536 (OpenAI embeddings)
- Distance metric: Cosine similarity
- ef_construction: 128 (index-time quality)
- m: 16 (connections per node)
```

### Vector Similarity Example

```
Query: "kids friendly activities"
Query Embedding: [0.234, -0.512, 0.891, 0.123, ..., 0.456] (1536 dimensions)

Document A embedding: [0.245, -0.520, 0.885, 0.120, ..., 0.458]
Document B embedding: [0.195, -0.498, 0.892, 0.140, ..., 0.445]
Document C embedding: [0.512, 0.234, -0.654, 0.876, ..., -0.123]

Cosine Similarity = (A·B) / (||A|| × ||B||)

Doc A: (0.234×0.245) + (-0.512×-0.520) + ... = 0.987
Doc B: (0.234×0.195) + (-0.512×-0.498) + ... = 0.934  
Doc C: (0.234×0.512) + (-0.512×0.234) + ... = 0.654

Ranking: Doc A > Doc B > Doc C
```

---

## Practical Weighting Strategy

In our implementation:
```
Final Score = (0.4 × BM25_Score) + (0.6 × Vector_Score)
```

This means:
- **40% weight on BM25**: Captures explicit keywords
- **60% weight on Vector**: Captures semantic meaning

### Why 60/40?

Reasons we prefer semantic:
1. Users don't always know exact terminology
2. Synonyms are important (aqua park = splash park)
3. Context matters (spring = warm season)
4. Modern LLM embeddings capture nuance

Reasons we keep BM25:
1. Brand names are important (Royal Caribbean)
2. Numbers matter (2024 departure)
3. Exact matches should rank high
4. BM25 faster for exact term matching

### Tuning the Weights

You can adjust based on your use case:

```python
# Current (semantic-focused)
score = 0.4 * bm25 + 0.6 * vector

# More keyword-focused (e.g., product search)
score = 0.7 * bm25 + 0.3 * vector

# Perfectly balanced
score = 0.5 * bm25 + 0.5 * vector

# Vector-only (pure semantic)
score = 0 * bm25 + 1.0 * vector
```

---

## Implementation in Code

### OpenSearch Query Structure

```python
query = {
    "size": 5,
    "query": {
        "bool": {
            "must": [
                {"match": {"kids_friendly": True}},
                {"match": {"season": "spring"}}
            ],
            "should": [
                # BM25 Search (40% weight)
                {
                    "multi_match": {
                        "query": search_query,
                        "fields": [
                            "cruise_name^3",      # Boost name 3x
                            "kids_excursions^2",  # Boost 2x
                            "description",
                            "destination"
                        ],
                        "type": "best_fields",
                        "boost": 0.4  # 40% weight
                    }
                },
                # Vector Search (60% weight)
                {
                    "knn": {
                        "description_vector": {
                            "vector": query_embedding,
                            "k": 5
                        }
                    }
                }
            ]
        }
    }
}
```

---

## Performance Characteristics

| Metric | BM25 | Vector | Hybrid |
|--------|------|--------|--------|
| **Query Speed** | ~10ms | ~30ms | ~40ms |
| **Recall** | 70% | 80% | 92% |
| **Precision** | 80% | 75% | 88% |
| **Index Size** | 10MB | 500MB | 510MB |
| **Great for** | Keywords | Meaning | Everything |

---

## Troubleshooting Hybrid Search

### Problem: Getting irrelevant results
```
Solution: Adjust weighting toward BM25
score = 0.6 * bm25 + 0.4 * vector
```

### Problem: Missing exact matches
```
Solution: Add phrase matching
{
  "match_phrase": {
    "cruise_name": "Royal Caribbean"
  }
}
```

### Problem: Too many results
```
Solution: Reduce size or increase minimum score
"query": {
  "bool": {
    "minimum_should_match": 1,
    "must_not": [ ... ]
  }
}
```

### Problem: Slow searches
```
Solution: Check HNSW parameters
- Lower ef_construction (default 128)
- Reduce query k (default 5)
- Add more filters (must clauses)
```

---

## Advanced Techniques

### 1. Reciprocal Rank Fusion (RRF)
Instead of weight-based fusion, combine rankings:

```python
rrf_score = 1 / (k + rank_bm25) + 1 / (k + rank_vector)
# where k typically 60
```

### 2. Learning to Rank (LTR)
Use ML model to learn optimal weights from user behavior.

### 3. Multi-Field Vector Search
Create separate vectors for different fields:

```python
{
    "description_vector": [...],
    "excursions_vector": [...],
    "activities_vector": [...]
}
```

### 4. Query Expansion
Expand query with synonyms before searching:

```
Original: "kids activities"
Expanded: "kids activities children programs youth"
```

---

## Best Practices

1. **Always filter before search** (must clause)
   - Reduces search space
   - Improves performance
   - Better precision

2. **Boost important fields**
   - cruise_name^3 (most important)
   - kids_excursions^2
   - description (medium)

3. **Monitor search quality**
   - Log search queries
   - Track click-through rates
   - Measure precision/recall

4. **Iterate on weights**
   - Start with 0.5/0.5 split
   - Measure user satisfaction
   - Adjust toward better metric

5. **Keep embeddings fresh**
   - Re-embed when semantic model updates
   - Version your embeddings model
   - Track embedding version in metadata

---

## Resources

- [OpenSearch Vector Search](https://opensearch.org/docs/latest/search-plugins/neural-search/)
- [BM25 Algorithm](https://en.wikipedia.org/wiki/Okapi_BM25)
- [HNSW Paper](https://arxiv.org/abs/1802.02413)
- [OpenAI Embeddings](https://platform.openai.com/docs/guides/embeddings)

