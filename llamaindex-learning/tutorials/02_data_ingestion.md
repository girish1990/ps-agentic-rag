# Tutorial 2: Data Ingestion Deep Dive

## Why Data Ingestion Matters

Data ingestion is the first critical step. Quality input determines quality output.

## Data Sources

### Text Files (.txt)
```python
from llama_index.core import SimpleDirectoryReader

reader = SimpleDirectoryReader(
    input_dir="./data",
    required_exts=[".txt"]
)
documents = reader.load_data()
```

### PDF Files (.pdf)
```python
# Requires: pip install pypdf

from llama_index.readers.file import PDFReader

reader = PDFReader()
documents = reader.load_data(file=Path("./document.pdf"))
```

### CSV Files
```python
from llama_index.core import SimpleDirectoryReader
from llama_index.core.readers import CSVReader

# SimpleDirectoryReader handles CSV
reader = SimpleDirectoryReader(
    input_dir="./data",
    required_exts=[".csv"]
)
documents = reader.load_data()
```

### Web Content
```python
from llama_index.readers.web import SimpleWebPageReader

reader = SimpleWebPageReader()
documents = reader.load_data(
    urls=["https://example.com/page1", "https://example.com/page2"]
)
```

### From Strings/Lists
```python
from llama_index.core import Document

documents = [
    Document(text="Your text here", metadata={"source": "api"}),
    Document(text="More text", metadata={"source": "api"}),
]
```

## Document Structure

Every document has:

```python
document = Document(
    text="The actual content",
    metadata={
        "file_name": "source.txt",
        "source": "web",
        "date": "2024-01-19",
        "category": "AI",
        # Add any custom metadata
    },
    id="unique-id"  # Optional unique identifier
)
```

## Data Preprocessing

### Cleaning Text
```python
def clean_text(text: str) -> str:
    # Remove extra whitespace
    text = " ".join(text.split())
    # Remove special characters if needed
    text = text.replace("\\n", " ")
    return text

cleaned_docs = [
    Document(text=clean_text(doc.text), metadata=doc.metadata)
    for doc in documents
]
```

### Removing Duplicates
```python
def remove_duplicates(documents: list) -> list:
    seen = set()
    unique_docs = []
    
    for doc in documents:
        # Use hash of content
        content_hash = hash(doc.text)
        if content_hash not in seen:
            seen.add(content_hash)
            unique_docs.append(doc)
    
    return unique_docs

documents = remove_duplicates(documents)
```

### Adding Context
```python
# Add filename to content
documents = [
    Document(
        text=f"Source: {doc.metadata['file_name']}\n{doc.text}",
        metadata=doc.metadata
    )
    for doc in documents
]
```

## Batch Processing Large Datasets

For large document collections:

```python
def batch_load(directory: str, batch_size: int = 100):
    """Load documents in batches"""
    all_files = list(Path(directory).glob("*"))
    
    for i in range(0, len(all_files), batch_size):
        batch_files = all_files[i:i+batch_size]
        batch_docs = []
        
        for file in batch_files:
            # Load individual file
            doc = load_file(file)
            batch_docs.append(doc)
        
        yield batch_docs

# Use batch loader
for batch in batch_load("./data"):
    # Process batch
    index.insert_nodes(parser.get_nodes_from_documents(batch))
```

## Metadata Best Practices

Always include relevant metadata:

```python
document = Document(
    text="Content here",
    metadata={
        # Essential
        "file_name": "document.pdf",
        "source": "internal_docs",  # Where it came from
        
        # Organizational
        "category": "technical",
        "department": "R&D",
        
        # Temporal
        "created_date": "2024-01-19",
        "last_updated": "2024-01-19",
        
        # Business
        "importance": "high",
        "confidential": False,
        
        # Technical
        "language": "en",
        "version": "1.0",
    }
)
```

## Handling Different Formats

### Mixed Format Directory
```python
def load_mixed_formats(directory: str):
    """Load various file types from directory"""
    all_documents = []
    
    data_dir = Path(directory)
    
    # Load TXT files
    txt_docs = SimpleDirectoryReader(
        input_dir=str(data_dir),
        required_exts=[".txt"]
    ).load_data()
    all_documents.extend(txt_docs)
    
    # Load PDF files
    pdf_files = list(data_dir.glob("*.pdf"))
    for pdf_file in pdf_files:
        pdf_doc = load_pdf(pdf_file)
        all_documents.append(pdf_doc)
    
    return all_documents

documents = load_mixed_formats("./data")
```

## Validation Checklist

Before indexing, verify:

- [ ] All documents loaded successfully
- [ ] No empty documents
- [ ] Metadata is consistent
- [ ] No sensitive information accidentally included
- [ ] Document sizes are reasonable (not too large)
- [ ] No encoding issues (UTF-8)
- [ ] Duplicates removed if applicable

```python
def validate_documents(documents: list) -> bool:
    """Validate document collection"""
    
    print(f"Total documents: {len(documents)}")
    
    # Check for empty documents
    empty = [d for d in documents if not d.text.strip()]
    if empty:
        print(f"⚠️  {len(empty)} empty documents found")
    
    # Check metadata
    for doc in documents[:5]:
        print(f"Sample metadata: {doc.metadata.keys()}")
    
    # Check sizes
    sizes = [len(d.text) for d in documents]
    print(f"Size range: {min(sizes)} - {max(sizes)} chars")
    
    return True

validate_documents(documents)
```

## Common Issues and Solutions

### Issue: Files not loading
**Solution**: Check file paths and encoding

```python
import glob

# Use absolute paths
data_dir = Path(__file__).parent.parent / "data"

# Verify files exist
files = glob.glob(str(data_dir / "*.txt"))
print(f"Found {len(files)} files")

# Load with error handling
documents = []
for file in files:
    try:
        doc = SimpleDirectoryReader(input_files=[file]).load_data()
        documents.extend(doc)
    except Exception as e:
        print(f"Error loading {file}: {e}")
```

### Issue: Memory issues with large datasets
**Solution**: Use streaming or batch processing

```python
# Process in batches instead of all at once
documents_batches = [documents[i:i+100] for i in range(0, len(documents), 100)]

for batch in documents_batches:
    # Process each batch
    nodes = parser.get_nodes_from_documents(batch)
    index.insert_nodes(nodes)
```

### Issue: Encoding errors
**Solution**: Handle different encodings

```python
def read_with_encoding(file_path: str) -> str:
    """Try different encodings"""
    encodings = ['utf-8', 'latin-1', 'cp1252']
    
    for encoding in encodings:
        try:
            with open(file_path, 'r', encoding=encoding) as f:
                return f.read()
        except UnicodeDecodeError:
            continue
    
    raise ValueError(f"Could not decode {file_path}")
```

## Performance Tips

1. **Parallel loading** for multiple files
2. **Streaming** for large files
3. **Caching** frequently used documents
4. **Async operations** for I/O-bound tasks

## Next Steps

- Practice loading different file types
- Experiment with metadata strategies
- Build a robust data pipeline
- Monitor data quality metrics

---

Once you have clean, well-organized data, move to indexing!
