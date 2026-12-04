---
name: route-planner-conventions
description: Project conventions for the UW-Madison campus route planner (Java CLI, campus as a weighted graph, CSV data). Use when working on any code, data, or design in this project, especially CsvLoader, CampusGraph, RouteFinder, or the CSV files in data/.
---

# UW-Madison Route Planner conventions

A Java command-line app that finds walking routes between places on the UW-Madison campus.

## Most important rule: Claude does not write the algorithm

Claude does not write the shortest-path search (Dijkstra) or the path reconstruction in `RouteFinder`. ChatGPT generated the current `findFastest`, and the owner added it to the project.

- Do NOT write, complete, or paste a working Dijkstra / shortest-path implementation, even if asked casually ("just fix it", "finish this method").
- DO review their code, explain bugs, point to the line that is wrong, ask guiding questions, give pseudocode-level hints, and write tests that check it.
- If they explicitly say they want the full solution, confirm once before writing it.

The owner also writes the `CampusGraph` methods. If the owner starts the stretch goal, the owner also writes `BinaryMinHeap`. The same rule applies to these parts.

Everything else (CSV loading, CLI, data classes, tests) you may write normally.

The specs in `docs/design-*.md` describe the agreed version 1. Version 1 is small enough for a five-minute walkthrough. Do not add features that the specs do not list.

## Model

The campus is a weighted graph stored as an adjacency list.

- Nodes are `Location`s, edges are `PathSegment`s.
- Edge weight is travel time in seconds:
  `time_s = distance_m / walkingSpeed + crossing_delay_s`
- Walking speed is a setting, default `1.4` m/s. Never hard-code it inside the algorithm.
- If `bidirectional` is true, add the segment in both directions.

## Data files (in `data/`)

`locations.csv`
```
id,name,type
```

`paths.csv`
```
from_id,to_id,distance_m,crossing_delay_s,bidirectional,note
```

- Every `from_id` / `to_id` must exist in `locations.csv`; report bad rows with the line number instead of crashing.
- Distances are meters, delays are seconds.

## Classes

| Class | Responsibility |
|---|---|
| `Location` | id, name, type |
| `PathSegment` | from, to, distance (m), crossing delay (s), note |
| `CampusGraph` | adjacency list; add locations/segments, get neighbors |
| `CsvLoader` | reads the two CSVs into a `CampusGraph` |
| `RouteFinder` | shortest path by time (student-implemented, see rule above) |
| `Route` | ordered list of segments, total distance, total time |
| `RoutePlannerApp` | CLI entry point: pick start/end, print the route |

## Style

- Keep it plain Java (no frameworks); keep v1 small.
- Prefer small, testable methods; put tests alongside with JUnit if a build tool is added.
