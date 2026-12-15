💻 Code Block Solutions
===

For this challenge you will use the `agent-memory-lab.ipynb` notebook in the Code Editor.

> [!NOTE]
> The solutions to the exercises are provided below. If you don't need them, collapse this window by clicking the **Hide Instructions** button. You can toggle it back on at any time.


CODE_BLOCK_1
===
Paste the following into the notebook:
```python
chats.insert_one(msg_obj)
```

CODE_BLOCK_2
===
```python
chats.find({"session_id": session_id}, {"_id": 0, "role": 1, "content": 1}).sort("timestamp", pymongo.ASCENDING)
```

CODE_BLOCK_3
===
```python
vo.embed(texts=[text], model="voyage-4", input_type=input_type)
```

CODE_BLOCK_4
===
```python
embds_obj.embeddings[0]
```

CODE_BLOCK_5
===
```python
preferences.insert_many(docs)
```

CODE_BLOCK_6
===
```python
preferences.find({"user_id": user_id}, {"_id": 0, "content": 1, "timestamp": 1}).sort("timestamp", pymongo.DESCENDING)
```

CODE_BLOCK_7
===
Paste the following into the notebook:
```python
[{"role": "user", "content": prompt}]
```

CODE_BLOCK_8
===
```python
"object"
```

CODE_BLOCK_9
===
```python
["title", "description"]
```

CODE_BLOCK_10
===
```python
get_embedding(procedure["description"], "document")
```

CODE_BLOCK_11
===
```python
procedures.insert_one(procedure_doc)
```

CODE_BLOCK_12
===
```python
get_embedding(query, "query")
```

CODE_BLOCK_13
===
```python
[
        {
            "$vectorSearch": {
                "index": VS_INDEX_NAME,
                "path": "embedding",
                "queryVector": query_embedding,
                "numCandidates": 100,
                "limit": 5
            }
        },
        {"$project": {"_id": 0, "title": 1, "description": 1}}
    ]
```

CODE_BLOCK_14
===
Paste the following into the notebook:
```python
procedures.aggregate(pipeline)
```

CODE_BLOCK_15
===
```python
store_chat_message(session_id, "user", user_input)
```

CODE_BLOCK_16
===
```python
get_chat_history(session_id)
```

CODE_BLOCK_17
===
```python
store_chat_message(session_id, "assistant", content)
```

CODE_BLOCK_18
===
```python
execute_tool(tool_name, tool_args, session)
```

CODE_BLOCK_19
===
```python
store_chat_message(session_id, "user", tool_outputs)
```
