# setup-mcp

```mermaid
flowchart TD
  add[the ableton server is added<br/>to the project's MCP servers,<br/>telemetry off] --> install{Remote Script<br/>installs into Live?}
  install -- "no" --> err[/the error and the fix/]
  install -- "yes" --> tools{ableton tools<br/>in this session?}
  tools -- "no" --> steps[/"restart Live, pick AbletonMCP<br/>as a Control Surface,<br/>restart the session"/]
  tools -- "yes" --> try[/the open set's tempo<br/>and track count/]
  steps --> undo[/how to undo it/]
  try --> undo
```
