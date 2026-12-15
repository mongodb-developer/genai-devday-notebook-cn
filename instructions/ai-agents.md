💻 Code Block Solutions
===

For this challenge you will use the `ai-agents-lab.ipynb` notebook in the Code Editor.

> [!NOTE]
> The solutions to the exercises are provided below. If you don't need them, collapse this window by clicking the **Hide Instructions** button. You can toggle it back on at any time.


CODE_BLOCK_1
===
Paste the following into the notebook:
```python
bookings.insert_one(booking)
```

CODE_BLOCK_2
===
```python
MongoDBDatabase.from_connection_string(connection_string=MONGODB_URI, database="data")
```

CODE_BLOCK_3
===
```python
MongoDBDatabaseToolkit(db=db, llm=llm)
```

CODE_BLOCK_4
===
```python
toolkit.get_tools()
```

CODE_BLOCK_5
===
```python
tools_map["mongodb_list_collections"].invoke("")
```

CODE_BLOCK_6
===
```python
tools_map["mongodb_schema"].invoke("listings")
```

CODE_BLOCK_7
===
Paste the following into the notebook:
```python
llm.bind_tools(tools)
```

CODE_BLOCK_8
===
```python
prompt | bind_tools
```

CODE_BLOCK_9
===
```python
state["messages"]
```

CODE_BLOCK_10
===
```python
llm_with_tools.invoke(messages)
```

CODE_BLOCK_11
===
```python
tool.invoke(tool_call["args"])
```

CODE_BLOCK_12
===
```python
graph.add_node("agent", agent_node)
```

CODE_BLOCK_13
===
```python
graph.add_node("tools", tool_node)
```

CODE_BLOCK_14
===
Paste the following into the notebook:
```python
graph.add_node("confirm", confirm_node)
```

CODE_BLOCK_15
===
```python
graph.add_edge(START, "agent")
```

CODE_BLOCK_16
===
```python
graph.add_edge("tools", "agent")
```

CODE_BLOCK_17
===
```python
graph.add_edge("confirm", "tools")
```

CODE_BLOCK_18
===
```python
graph.add_conditional_edges(
    "agent",
    route_tools,
    {"tools": "tools", "confirm": "confirm", END: END},
)
```

CODE_BLOCK_19
===
```python
MongoDBSaver(mongodb_client)
```

CODE_BLOCK_20
===
```python
graph.compile(checkpointer=checkpointer)
```

CODE_BLOCK_21
===
```python
{"configurable": {"thread_id": thread_id}}
```
