# UW–Madison Campus Walking Route Planner

A Java command-line program that finds the fastest walking route between two places on the
UW–Madison campus. It shows each stop on the route, the total distance and the estimated
walking time. This project uses the concepts from CS 400: weighted graphs, adjacency lists,
priority queues and Dijkstra's algorithm.

```
$ java -jar target/route-planner.jar COMP_SCI ENGR_HALL
Route from Computer Sciences to Engineering Hall

 1. Computer Sciences
      walk 60 m (43 s) - ESTIMATE
 2. Dayton St & Orchard St
      walk 170 m (2 min 1 s) - ESTIMATE - Dayton St sidewalk
 3. Dayton St & Randall Ave
      walk 140 m (1 min 40 s) - ESTIMATE - Randall Ave sidewalk
 4. Johnson St & Randall Ave
      walk 70 m (50 s) + wait 15 s - ESTIMATE - crosses Johnson St at Randall Ave
 5. Engineering Hall

Total: 440 m, 5 min 29 s
```

In this example, the route is 60 m longer than the shortest route. However, it is 17 s faster,
because it avoids a long wait at the Johnson St crossing at Orchard St.

## Status

The program is complete. **The campus data is a draft.** Every distance and every crossing
delay in `data/paths.csv` is an estimate, and each row has `ESTIMATE` in its note. The data
covers a small area around the Computer Sciences building.

## Requirements

- Java 17 or later
- Maven 3.9 or later

## Build and test

```
mvn package
```

This command runs all tests and creates `target/route-planner.jar`.

## Run

Run the program from the project folder, because it reads the files in `data/`:

```
java -jar target/route-planner.jar <start> <end>
```

- Each argument is a location id or a location name, for example `COMP_SCI` or
  `"Computer Sciences"`. The match ignores upper and lower case.
- Put a name with spaces in quotes.
- If the program does not know a location, it prints the list of all locations.
- If an error occurs, the program prints one message to standard error and exits with
  status 1.

## How it works

1. **The graph.** Each building and each intersection is a node. Each walkable segment is a
   directed edge. The graph is an adjacency list: a map from each location id to its list
   of outgoing segments.
2. **The edge weight.** The weight is the travel time in seconds:
   `distance_m / walking speed + crossing_delay_s`. The walking speed is 1.4 m/s. The
   crossing delay is on the segment that crosses the street, not on the intersection.
3. **The search.** `RouteFinder` uses Dijkstra's algorithm with `java.util.PriorityQueue`.
   The queue has no decrease-key operation, so the search adds a new entry when it finds a
   faster time. It skips an old entry when the entry leaves the queue. The search stops
   when it removes the end location from the queue.
4. **The route.** For each location, the search stores the segment that reached it. The
   program follows these segments back from the end to build the route.

## Data files

`data/locations.csv`:

```
id,name,type
COMP_SCI,Computer Sciences,building
```

`data/paths.csv`:

```
from_id,to_id,distance_m,crossing_delay_s,bidirectional,note
JOHNSON_RANDALL,ENGR_HALL,70,15,true,crosses Johnson St at Randall Ave
```

- Line 1 of each file must be the exact header.
- Save the files as UTF-8 text. In a spreadsheet program, use the "CSV UTF-8" format.
- The loader stops at the first bad row and names the file and the line number.

`docs/design-csv-data-loader.md` lists every rule.

## Project structure

| Path | Content |
|---|---|
| `src/main/java/routeplanner/` | The program: `CampusGraph`, `CsvLoader`, `RouteFinder`, `Route`, `RoutePlannerApp` and the records |
| `src/test/java/routeplanner/` | JUnit 5 tests |
| `src/test/resources/example/` | A small test graph with a known fastest route |
| `data/` | The campus data |
| `docs/` | One design spec for each feature |
