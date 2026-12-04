# Design: Routing

Status: built.
Depends on: `docs/design-graph-model.md`. The tests also use `CsvLoader` from
`docs/design-csv-data-loader.md`.

## Problem

The planner must find the route with the lowest estimated walking time between two
locations. A shorter route is not always faster, because a crossing can add a wait.

## Technical Plan

- `RouteFinder` uses Dijkstra's algorithm. The edge weight is
  `PathSegment.travelTimeSeconds(walkingSpeed)`. All weights are greater than 0, because
  the loader rejects a distance of 0 or less and a negative delay.
- The search uses `java.util.PriorityQueue` as a min-priority queue.
- `java.util.PriorityQueue` has no decrease-key operation. When the search finds a
  shorter time for a node, the search adds a new queue entry. When the search removes an
  old entry for a node that it already visited, the search skips that entry.
- For each node, the search records the segment that reached the node. The search
  follows these segments back from the end to rebuild the route. A map from each node to
  its previous node is not enough: two parallel segments can connect the same two nodes,
  and the previous node does not tell which segment the route used.
- `RouteFinder` returns a `Route` with the ordered segments and the two totals.

## Alternatives

- **Own binary min-heap in version 1.** Moved to a stretch goal. It doubles the routing
  work. A clear explanation of the old entries already shows an understanding of the
  priority queue. See "Stretch goal".
- **Own heap with decrease-key.** Rejected. It needs a map from each node to its position
  in the array, and it is the hardest option to debug.
- **Distance as the weight.** Rejected. The goal is the fastest route, not the shortest
  route.

## Detailed Implementation

### Ownership

This rule is the most important rule in this spec.

- ChatGPT generated the Dijkstra search and the path reconstruction in `RouteFinder`.
  The project owner added this code to the project. Claude must not write, complete or
  paste code for these parts. Claude can review this code, explain bugs and give hints.
- Claude writes `Route` and the tests.

### `Route` (record)

| Component | Type | Meaning |
|---|---|---|
| `startId` | `String` | The id of the start location. |
| `endId` | `String` | The id of the end location. |
| `segments` | `List<PathSegment>` | The segments in order from the start to the end. The `toId` of each segment equals the `fromId` of the next segment. |
| `totalDistanceM` | `double` | The sum of `distanceM` for all segments. |
| `totalTimeS` | `double` | The sum of `travelTimeSeconds(speed)` for all segments. `RouteFinder` can add up the segments or use the time that the search found for the end. The two values are equal for a correct search, and the route checks in the tests compare them. |

Method: `List<String> stopIds()` returns `startId`, then the `toId` of each segment.

The compact constructor stores `List.copyOf(segments)`. So the list cannot change, and a
later change to the caller's list has no effect. A `null` list or a `null` segment throws
`NullPointerException`. The record does not check the chain of segments or the totals.
`RouteFinder` must create a correct route.

### `RouteFinder` (class)

- Constructor: `RouteFinder(CampusGraph graph, double walkingSpeedMps)`.
  If `graph` is `null`, the constructor throws `NullPointerException`. If
  `walkingSpeedMps` is not greater than 0, the constructor throws
  `IllegalArgumentException`.
- Method: `Optional<Route> findFastest(String startId, String endId)`.

Behavior of `findFastest`:

| Case | Result |
|---|---|
| `startId` or `endId` is not in the graph | Throws `IllegalArgumentException`. This check comes first, so an unknown id throws even if `startId` equals `endId`. |
| `startId` equals `endId` | A route with no segments, 0 m and 0 s. |
| No route exists | `Optional.empty()`. |
| Otherwise | The route with the lowest `totalTimeS`. |

Correctness requirements:

- The search must stop when it removes the end location from the queue. The search must
  not stop when the end location first gets a time. A later step can find a better time.
- The search must never replace a better time with a worse time.
- The search must skip a queue entry for a location that it already visited.
- If two routes have the same total time, either route is correct. Tests must not depend
  on the choice.

Expected cost: O(E log E) time with this queue method. E is the number of segments.

### Test graph

Put these files in `src/test/resources/example/`. The tests find the files on the
class path with `getResource` and convert the URL to a `Path`. The numbers are invented for practice.
They are not campus measurements.

`locations.csv`:

```
id,name,type
S,Start,building
A,Corner A,intersection
B,Corner B,intersection
C,Corner C,intersection
T,Target,building
U,Beyond Target,building
D,Disconnected,building
```

`paths.csv`:

```
from_id,to_id,distance_m,crossing_delay_s,bidirectional,note
S,A,140,0,true,
A,T,140,90,true,busy street crossing
A,C,70,45,true,small crossing
S,B,112,0,true,
B,C,140,0,true,
C,T,98,0,true,
T,U,70,0,true,
```

At 1.4 m/s, the travel times are: S–A 100 s, A–T 190 s, A–C 95 s, S–B 80 s,
B–C 100 s, C–T 70 s, T–U 50 s.

### Tests (`RouteFinderTest`)

Compare decimal values with a tolerance of 1e-6. Each case must fail if the bug in the
last column exists.

A search that compares the times before every change gets the correct route even if it
does not skip old entries. In this search, the skip only saves work. The S to U case
catches a missing skip only in a search that changes something when an entry leaves the
queue.

Each test in `RouteFinderTest` has a time limit of 5 seconds:
`@Timeout(value = 5, unit = TimeUnit.SECONDS, threadMode = Timeout.ThreadMode.SEPARATE_THREAD)`
on the class. The test runs in a separate thread, so a search that never ends fails the
test, and the build does not hang.

| From | To | Speed (m/s) | Expected stops | Distance (m) | Time (s) | Bug that the test catches |
|---|---|---|---|---|---|---|
| S | T | 1.4 | S, B, C, T | 350 | 250 | The search stops when T first gets a time, or it uses distance as the weight. |
| S | T | 0.8 | S, A, C, T | 308 | 430 | The speed does not reach the weight. |
| S | U | 1.4 | S, B, C, T, U | 420 | 300 | The search mishandles the old entry T(290). That entry leaves the queue after T(250) and before U(300). Two bugs fail this case. First, the search stops at the old entry (`break`) instead of skipping it (`continue`), so it finds no route to U. Second, the search treats the old entry as a new entry. For example, a search that records the segment for a node when its entry leaves the queue then records A to T, and the route becomes S, A, T, U. The S to T case cannot catch these bugs, because that search stops at T(250), before T(290) leaves the queue. |
| S | D | 1.4 | none | none | none | The search crashes, returns a route or never ends when the end is unreachable. The result must be `Optional.empty()`. |
| S | S | 1.4 | S | 0 | 0 | The search mishandles a start that equals the end. |

For each route, the test also checks these points:

- `startId` and `endId` are correct.
- The first segment starts at `startId`. Each other segment starts where the previous
  segment ends. The `stopIds()` check makes sure that the last segment ends at `endId`.
- Each segment exists in the graph.
- `totalDistanceM` and `totalTimeS` equal the sums over the segments.

Other tests:

- An unknown start id or end id throws `IllegalArgumentException`.
- An unknown id throws `IllegalArgumentException` even if the start id equals the end id.
  This test catches a search that checks for the same start and end before it checks the
  ids.
- A speed of 0 or a negative speed throws `IllegalArgumentException`.
- A `null` graph throws `NullPointerException`.

Tests on small graphs that the test builds in code, with locations S and T, at 1.4 m/s:

- **Parallel segments.** Two segments connect S and T. The first one is 140 m with a
  90 s crossing (190 s). The second one is 210 m with no crossing (150 s). The route must
  use exactly the second segment, and the time must be 150 s. This test catches a search
  that uses the first segment between two locations.
- **One-way segment.** Only S → T exists. A route from S to T exists. A route from T to S
  is `Optional.empty()`.

`RouteTest`:

- `stopIds()` of a route with no segments returns only the start id.
- `stopIds()` returns the start id, then the end id of each segment.
- A later change to the list that the caller gave does not change the route.

### Hand trace for S to T at 1.4 m/s

The owner can use this table in the walkthrough, next to the first test case.

| Step | Visit | A | B | C | T |
|---|---|---|---|---|---|
| 0 | none | ∞ | ∞ | ∞ | ∞ |
| 1 | S (0) | 100 via S | 80 via S | ∞ | ∞ |
| 2 | B (80) | 100 | 80 | 180 via B | ∞ |
| 3 | A (100) | 100 | 80 | 180 (195 via A is worse) | 290 via A |
| 4 | C (180) | 100 | 80 | 180 | 250 via C |
| 5 | T (250) | Stop | | | |

### Stretch goal: own binary min-heap

This goal is not part of version 1. Start it only after all routing tests pass.

- The owner writes `BinaryMinHeap`, an array-based binary min-heap.
- At that time, add a small queue interface. `RouteFinder` then works with either queue.
- Every routing test runs with both queues. Both queues must give the same routes.
- `BinaryMinHeap` tests: elements in a random order leave the heap in sorted order.
  An empty heap throws `NoSuchElementException` on remove. Duplicates are allowed.

## Changes

- 2026-12-03: The scope is smaller for a five-minute walkthrough. `BinaryMinHeap`,
  `MinPriorityQueue` and `QueueKind` move to a stretch goal. `RouteFinder` has one
  constructor. The test cases T to S and S to T at 0.5 m/s are removed. Each remaining
  case names the bug that it catches.
- 2026-12-03: Added the route checks for each test case, a negative-speed test and
  `RouteTest`. `Route` stores a copy of its segment list. Claude wrote the `RouteFinder`
  constructor. The search and the path reconstruction are still the owner's work.
- 2026-12-04: Fixes after a mean-review. Added tests for parallel segments and a one-way
  segment. `findFastest` did not change.
- 2026-12-04: Fixes after a goldfish test. The Technical Plan now says that the search
  records the segment that reached each node, as the code does. Before, it said "previous
  node", which loses the segment when two segments are parallel. The S to U case now names
  the exact bug that it catches. The spec now describes the `Route` copy, the order of the
  input checks, the check of the first segment, the speed of the in-code tests and how the
  tests find the test graph. No code changed. A second goldfish test found that the first
  new text for the S to U case was wrong. The case now names the bug that it really
  catches. The spec now says that the S to D test has no time limit, and where
  `totalTimeS` can come from.
- 2026-12-04: Added a time limit of 5 seconds to every routing test, so the S to D case
  now catches a search that never ends. Added a test for an unknown id when the start id
  equals the end id. The S to U case now also names the most likely bug that it catches:
  `break` instead of `continue` for an old entry. `findFastest` did not change.
- 2026-12-04: Mean-review item 12. The constructor now rejects a `null` graph.
  `PathSegment` now rejects a weight of 0 or less, see `docs/design-graph-model.md`.
  `findFastest` did not change.
- 2026-12-04: Correction of the ownership. ChatGPT generated the search and the path
  reconstruction in `findFastest`. The earlier entries in this list and commit `abfcbaf`
  say that the owner wrote this code. That statement is wrong. `findFastest` did not
  change.
