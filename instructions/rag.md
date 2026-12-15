💻 Code Block Solutions
===

For this challenge you will use the `ai-rag-lab.ipynb` notebook in the Code Editor.

> [!NOTE]
> The solutions to the exercises are provided below. If you don't need them, collapse this window by clicking the **Hide Instructions** button. You can toggle it back on at any time.

CODE_BLOCK_1
===
Paste the following into the notebook:
```python
text_splitter.split_text(text)
```

CODE_BLOCK_2
===
```python
vo.contextualized_embed(inputs=[content], model="voyage-context-4", input_type=input_type)
```

CODE_BLOCK_3
===
```python
get_chunks(doc, "body")
```

CODE_BLOCK_4
===
```python
get_embeddings(chunks, "document")
```

CODE_BLOCK_5
===
```python
chunk_doc["body"] = chunk
```

CODE_BLOCK_6
===
```python
chunk_doc["embedding"] = embedding
```

CODE_BLOCK_7
===
```python
vo.contextualized_embed(model="voyage-context-4", inputs=[doc["body"]], input_type="document", enable_auto_chunking=True)
```

CODE_BLOCK_8
===
```python
result.chunk_texts
```

CODE_BLOCK_9
===
```python
result.embeddings
```

CODE_BLOCK_10
===
Paste the following into the notebook:
```python
knowledge.insert_many(embedded_docs)
```

CODE_BLOCK_11
===
```python
get_embeddings([user_query], "query")
```

CODE_BLOCK_12
===
```python
[
        {
            "$vectorSearch": {
                "index": VS_INDEX_NAME,
                "queryVector": query_embedding,
                "path": "embedding",
                "numCandidates": 150,
                "limit": 5
            }
        },
        {
            "$project": {
                "_id": 0,
                "body": 1,
                "metadata.productName": 1,
                "metadata.contentType": 1,
                "updated": 1,
                "score": {"$meta": "vectorSearchScore"}
            }
        }
    ]
```

CODE_BLOCK_13
===
```python
knowledge.aggregate(pipeline)
```

CODE_BLOCK_14
===
```python
{
    "name": VS_INDEX_NAME,
    "type": "vectorSearch",
    "definition": {
        "fields": [
            {
                "type": "vector",
                "path": "embedding",
                "numDimensions": 1024,
                "similarity": "cosine"
            },
            {"type": "filter", "path": "metadata.productName"}
        ]
    }
}
```

CODE_BLOCK_15
===
```python
[
    {
        "$vectorSearch": {
            "index": VS_INDEX_NAME,
            "path": "embedding",
            "queryVector": query_embedding,
            "numCandidates": 150,
            "limit": 5,
            "filter": {"metadata.productName": "MongoDB Atlas"}
        }
    },
    {
        "$project": {
            "_id": 0,
            "body": 1,
            "metadata.productName": 1,
            "metadata.contentType": 1,
            "updated": 1,
            "score": {"$meta": "vectorSearchScore"}
        }
    }
]
```

CODE_BLOCK_16
===
```python
{
    "name": VS_INDEX_NAME,
    "type": "vectorSearch",
    "definition": {
        "fields": [
            {
                "type": "vector",
                "path": "embedding",
                "numDimensions": 1024,
                "similarity": "cosine"
            },
            {"type": "filter", "path": "metadata.contentType"},
            {"type": "filter", "path": "updated"}
        ]
    }
}
```

CODE_BLOCK_17
===
Paste the following into the notebook:
```python
[
    {
        "$vectorSearch": {
            "index": VS_INDEX_NAME,
            "path": "embedding",
            "queryVector": query_embedding,
            "numCandidates": 150,
            "limit": 5,
            "filter": {
                "$and": [
                    {"metadata.contentType": "Tutorial"},
                    {"updated": {"$gte": "2024-05-19"}}
                ]
            }
        }
    },
    {
        "$project": {
            "_id": 0,
            "body": 1,
            "metadata.productName": 1,
            "metadata.contentType": 1,
            "updated": 1,
            "score": {"$meta": "vectorSearchScore"}
        }
    }
]
```

CODE_BLOCK_18
===
```python
vector_search(user_query)
```

CODE_BLOCK_19
===
```python
create_prompt(user_query)
```

CODE_BLOCK_20
===
```python
[{"role": "user", "content": prompt}]
```

CODE_BLOCK_21
===
```python
vo.rerank(user_query, documents, model="rerank-2.5", top_k=5)
```

CODE_BLOCK_22
===
```python
history.create_index("session_id")
```

CODE_BLOCK_23
===
```python
history.insert_one(message)
```

CODE_BLOCK_24
===
```python
history.find({"session_id": session_id}).sort("timestamp", pymongo.ASCENDING)
```

CODE_BLOCK_25
===
```python
retrieve_session_history(session_id)
```

CODE_BLOCK_26
===
```python
store_chat_message(session_id, "user", user_query)
    store_chat_message(session_id, "assistant", answer)
```
