# Design: Graph model

Status: built.
Depends on: nothing. Build this feature first.

## Problem

The route planner needs an in-memory model of the campus. The model must store
locations and walkable segments. A shortest-path search must be able to read the model
quickly by location id.

## Technical Plan

The campus is a weighted, directed graph. The graph uses an adjacency list.

- A node is a `Location`. A location is a building or an intersection.
- An edge is a `PathSegment`. A segment is one walkable part of a path in one direction.
- Each node has a `String` id. The graph uses `String` ids as keys in a `HashMap`. The
  graph does not use integer indexes.
- A segment stores two ids, a note and two measured values: the distance in meters and
  the crossing delay in seconds. The segment does not store a time.
- The edge weight is the travel time in seconds. The search calculates the weight for a
  given walking speed:
  `travel time = distance_m / walkingSpeed + crossing_delay_s`.
- The walking speed is a setting. The default speed is 1.4 m/s. The graph does not know
  the walking speed.
- The crossing delay belongs to the segment that crosses the street. The delay does not
  belong to an intersection node. A route can pass through an intersection without a
  crossing, and that route must not get the delay.
- The graph stores directed edges only. The CSV loader adds two edges for a bidirectional
  row. See `docs/design-csv-data-loader.md`.

## Alternatives

- **Adjacency matrix.** Rejected. A campus graph is sparse. Most nodes have 2 to 4
  neighbors. A matrix uses O(V²) memory. Finding the neighbors of a node takes O(V) time.
- **Integer indexes and arrays.** Rejected. Arrays are a little faster. However, they
  need a second map from id to index, and ids are easier to read in a debugger and in
  test output. With fewer than 100 nodes, speed does not matter.
- **Crossing delay on the node.** Rejected. See the reason in the Technical Plan.
- **Time stored on the segment at load time.** Rejected. A change to the walking speed
  then means that the program must reload the graph.
- **Undirected edges.** Rejected. Directed edges let a later version give the two
  directions different delays without a change to the model.
- **Latitude and longitude on each location.** Rejected for version 1. Routing uses the
  measured distance, so the coordinates have no use yet.

## Detailed Implementation

### Project setup

- Java 17 or later. The model uses Java records.
- Maven with JUnit 5. `mvn test` runs all tests.
- `pom.xml` sets `maven.compiler.release` to `17` and `finalName` to `route-planner`. The
  jar manifest names the main class `routeplanner.RoutePlannerApp`. So `mvn package`
  creates `target/route-planner.jar`, and `java -jar` can run it.
- One package: `routeplanner`.
- Main source files go in `src/main/java/routeplanner/`.
- Test source files go in `src/test/java/routeplanner/`.
- Test data files go in `src/test/resources/`.
- No frameworks and no CSV library. The code uses only the Java standard library.

### Ownership

The project owner implements `CampusGraph` as CS 400 practice. Claude wrote the class
skeleton: the class and the method signatures. The owner wrote the fields and the method
bodies. At the owner's request, Claude wrote the Javadoc on 2026-12-04. The owner
reviewed it. Claude writes the records `Location` and `PathSegment`, the enum `LocationType`
and the tests.

### `LocationType` (enum)

Two values: `BUILDING` and `INTERSECTION`.

### `Location` (record)

The order of the rows in each record table is the order of the record components.

| Component | Type | Rule |
|---|---|---|
| `id` | `String` | Not empty. Only the ASCII letters `A`–`Z` and `a`–`z`, the digits `0`–`9` and `_`. |
| `name` | `String` | Not empty. The name that the user sees. |
| `type` | `LocationType` | Not null. |

The record does not check its rules. `CsvLoader` checks the rules before it creates a
location.

### `PathSegment` (record)

| Component | Type | Rule |
|---|---|---|
| `fromId` | `String` | The id of the start location of this segment. |
| `toId` | `String` | The id of the end location of this segment. |
| `distanceM` | `double` | Greater than 0. Meters. |
| `crossingDelayS` | `double` | 0 or more. Seconds. |
| `note` | `String` | Not null. An empty string means no note. |

Methods:

- `travelTimeSeconds(double speedMps)` returns `distanceM / speedMps + crossingDelayS`.
- `reversed()` returns a new segment with `fromId` and `toId` swapped. The other
  components do not change.

The compact constructor checks the values, so a segment can never have a weight of 0 or
less. Dijkstra's algorithm gives a wrong answer with no error if a weight is negative.

- If `fromId`, `toId` or `note` is `null`, it throws `NullPointerException`.
- If `distanceM` is not a finite number greater than 0, it throws
  `IllegalArgumentException`.
- If `crossingDelayS` is not a finite number of 0 or more, it throws
  `IllegalArgumentException`.

`CsvLoader` checks the same rules first, so that its messages can name the file and the
line. `RouteFinder` checks the speed.

### `CampusGraph` (class)

Storage:

- A `LinkedHashMap<String, Location>` from id to location.
- A `LinkedHashMap<String, List<PathSegment>>` from id to the outgoing segments.
- `LinkedHashMap` keeps the insertion order. The CLI lists locations in a stable order.

Methods:

| Method | Behavior |
|---|---|
| `addLocation(Location location)` | Adds the location with an empty list of segments. If the id already exists, throws `IllegalArgumentException`. |
| `addSegment(PathSegment segment)` | Adds the segment to the list of `segment.fromId()` only. If `fromId` or `toId` is not a known id, throws `IllegalArgumentException`. |
| `containsLocation(String id)` | Returns `true` if the id exists. |
| `getLocation(String id)` | Returns `Optional<Location>`. The optional is empty if the id does not exist. |
| `getNeighbors(String id)` | Returns a copy of the `List<PathSegment>` of outgoing segments. A location with no segments returns an empty list. If the id does not exist, throws `IllegalArgumentException`. |
| `getLocations()` | Returns a copy of the locations as a `Collection<Location>`, in insertion order. |

The `addSegment` method checks only the two ids. `CsvLoader` checks the other rules of a
segment.

`getNeighbors` and `getLocations` return an unmodifiable copy, made with `List.copyOf`.
So `getLocations` returns a `List` at run time. A later change to the graph does not change
a copy that a caller already has, and a caller cannot change the graph through the copy.
This rule replaces the 2026-12-03 entry in Changes.

### Tests (`PathSegmentTest`, `CampusGraphTest`)

- `travelTimeSeconds(1.4)` for 140 m and 0 s returns 100.0.
- `travelTimeSeconds(1.4)` for 140 m and 90 s returns 190.0.
- `reversed()` swaps the ids and keeps the distance, the delay and the note.
- A distance of 0, -1, `NaN` or infinity throws `IllegalArgumentException`.
- A delay of -0.5, `NaN` or infinity throws `IllegalArgumentException`.
- A delay of 0 and a distance of 0.001 are valid.
- A `null` id or note throws `NullPointerException`.
- `addSegment` adds the segment to the start location only.
- `addSegment` with an unknown id throws `IllegalArgumentException`.
- `getNeighbors` for a location with no segments returns an empty list.
- `addLocation` with a duplicate id throws `IllegalArgumentException` and keeps the first
  location.
- `addSegment` keeps the segments of one location in insertion order. Two segments
  between the same two locations are both kept.
- After `addSegment(segment)` and `addSegment(segment.reversed())`, `getNeighbors` of
  the start location returns only the segment. `getNeighbors` of the end location returns
  only the reversed segment.
- A rejected `addSegment` call does not change the graph.
- `containsLocation` and `getLocation` work for a known id and an unknown id. The id
  match is case-sensitive.
- `getNeighbors` for an unknown id throws `IllegalArgumentException`.
- `getLocations` keeps the insertion order. An empty graph returns an empty collection.

## Changes

- 2026-12-03: The scope is smaller for a five-minute walkthrough. The `lat` and `lon`
  components are removed from `Location`. `travelTimeSeconds` no longer checks the
  speed, because `RouteFinder` checks it. `getNeighbors` and `getLocations` no longer
  must return unmodifiable collections. The test list is shorter.
- 2026-12-03: Added tests for the remaining CampusGraph methods and for edge cases:
  duplicate ids, insertion order, parallel segments, rejected segments and unknown ids.
- 2026-12-04: Fixes after a goldfish test. The spec now says that `Location` does not
  check its rules, that `addSegment` checks only the ids, and that `getNeighbors` and
  `getLocations` return copies. The spec now names the `pom.xml` settings and who wrote
  each part of `CampusGraph`. The test for both directions now says what it checks. A
  second goldfish test asked for exact rules, so the copies are now unmodifiable copies
  from `List.copyOf`, ids use only ASCII letters, and the table order is the component
  order.
- 2026-12-04: Mean-review item 12. `PathSegment` now checks its values in a compact
  constructor. Before, code that did not use `CsvLoader` could create a negative weight,
  and the search then gave a wrong answer with no error. `Location` still does not check
  its rules.
- 2026-12-04: Mean-review item 10. `CampusGraph` now has Javadoc on the class and on each
  public method, and the file ends with a newline. Claude wrote the Javadoc at the owner's
  request. The code did not change.
