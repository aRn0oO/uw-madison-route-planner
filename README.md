# UW–Madison Campus Walking Route Planner

A Java command-line program that finds the fastest walking route between two places on the
UW–Madison campus. It shows each stop on the route, the total distance and the estimated
walking time. This project uses the concepts from CS 400: weighted graphs, adjacency lists,
priority queues and Dijkstra's algorithm.

```
$ java -jar target/route-planner.jar COMP_SCI MORGRIDGE_HALL
Route from Computer Sciences to Morgridge Hall

 1. Computer Sciences
      walk 81 m (58 s) - main entrance on Dayton St
 2. Dayton St & Charter St
      walk 128 m (1 min 31 s) - west side of Charter St
 3. Johnson St & Charter St
      walk 69 m (49 s) + wait 15 s - ESTIMATE delay - crosses Johnson St at Charter St - signal
 4. Morgridge Hall

Total: 278 m, 3 min 34 s
```

In this example, the route is 13 m longer than the shortest route. However, it is 51 s faster,
because it avoids a long wait at the Johnson St crossing at Orchard St. The crossing delays
are estimates, so the real time saved can be different.

Each line rounds its own time to whole seconds, and the total is rounded once. So the
lines can add up to 1 or 2 seconds more or less than the total. In this example, the lines
add up to 3 min 33 s.

## Status

The program is complete. The campus data covers a small area around the Computer Sciences
building.

- The distances come from OpenStreetMap. Each distance is a straight line between mapped
  points, so a real walk can be a few meters longer.
- **The crossing delays are estimates.** Each row with a delay has `ESTIMATE` in its note.
  Only a measurement on site can verify a delay.
- The demo detour depends on two of these estimates. It assumes an average wait of 75 s at
  the Johnson St signal at Orchard St and 15 s at the Johnson St signal at Charter St. A
  standard traffic model with public data gives about 35 s for each signal. With equal
  waits, the demo has no detour. Timing the two signals on site can settle this.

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
JOHNSON_CHARTER,MORGRIDGE_HALL,69,15,true,ESTIMATE delay - crosses Johnson St at Charter St - signal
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

## Map data

The distances in `data/paths.csv` come from OpenStreetMap.
Map data © OpenStreetMap contributors, available under the Open Database License (ODbL):
<https://www.openstreetmap.org/copyright>.
