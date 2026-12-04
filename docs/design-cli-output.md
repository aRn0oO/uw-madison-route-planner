# Design: Command-line interface and output

Status: built.
Depends on: `docs/design-csv-data-loader.md` and `docs/design-routing.md`.

## Problem

The user runs the planner from a terminal. The user gives a start and an end. The
planner prints the stops along the route, the total distance and the estimated walking
time. Errors must be clear and must not show a Java stack trace.

## Technical Plan

- `RoutePlannerApp.main` reads two arguments, loads the data with `CsvLoader`, finds the
  route with `RouteFinder` and prints the result.
- Each argument is a location id or a location name. The match ignores upper and lower case.
- The walking speed is one constant in `RoutePlannerApp`: `WALKING_SPEED_MPS = 1.4`.
  `RoutePlannerApp` passes this constant to the `RouteFinder` constructor.
- The data files are always `data/locations.csv` and `data/paths.csv`, relative to the
  working directory.
- The output shows every stop, including intersections. Each segment shows its distance,
  its walking time and any crossing wait.

## Alternatives

- **Ids only.** Rejected. The user must then know the ids. Name matching is a few lines
  of code, and it makes the live demo easier.
- **An interactive menu.** Rejected. It is harder to test, and it is slower to use for a
  repeated query.
- **`--speed` and `--data` options and exit codes.** Rejected for version 1. They add
  work but do not show CS 400 skills. The tests still use other speeds through the
  `RouteFinder` constructor.
- **A separate `RouteFormatter` class.** Rejected. The output has only one simple format.
- **Buildings only in the output.** Rejected. The user cannot then see where the
  crossings are.

## Detailed Implementation

### Ownership

Claude writes `RoutePlannerApp` and its test.

### Running the program

- Build: `mvn package` creates `target/route-planner.jar`. The jar manifest names
  `routeplanner.RoutePlannerApp` as the main class.
- Run from the project folder: `java -jar target/route-planner.jar <start> <end>`
- A name with spaces must be in quotes: `"Memorial Union"`.

### Matching a location

1. The program removes spaces at the start and the end of the argument.
2. If the argument equals a location id, ignoring case, the program uses that location.
3. If not, and the argument equals a location name, ignoring case, the program uses the
   first matching location in file order.
4. If neither matches, the program prints an error and lists all locations.

### Output format

Example for a route with a crossing:

```
Route from Memorial Union to Bascom Hall

 1. Memorial Union
      walk 120 m (1 min 26 s)
 2. Park St & Langdon St
      walk 200 m (2 min 23 s) + wait 30 s - crosses Langdon St, signal
 3. Bascom Hall

Total: 320 m, 4 min 19 s
```

Rules:

- Each stop has a number, a period and the location name.
- Under each stop except the last stop, one line describes the segment to the next stop.
- The segment line starts with `walk <distance> m (<walk time>)`. The walk time is
  `distanceM / speed`, without the delay.
- If the crossing delay is greater than 0, the line adds ` + wait <delay> s`.
- If the note is not empty, the line adds ` - <note>`.
- The program rounds a distance to the nearest whole meter.
- The program rounds a time to the nearest whole second.
- A time under 60 s has the format `<s> s`. A time of 60 s or more has the format
  `<m> min <s> s`. A static method `formatTime(double seconds)` creates this text.

If the start equals the end, the output has one stop and the line `Total: 0 m, 0 s`.

### Errors

For each error, the program prints one message to standard error and exits with
status 1. The program never prints a stack trace.

| Case | Message |
|---|---|
| Not exactly two arguments | `Usage: java -jar target/route-planner.jar <start> <end>` |
| An unknown location | `Unknown location: "<argument>"`, then `Locations:`, then one line for each location: `  <id>  <name>` |
| No route exists | `No walking route found from <start name> to <end name>.` |
| A data file is missing or has no read permission (`FileSystemException`) | `Cannot read <file path>` |
| Another `IOException` | `Cannot read the data files in <data folder>: <exception message>` |
| A data problem: a bad row, a wrong header or a file that is not UTF-8 | The message from the `IllegalArgumentException` of `CsvLoader`. It starts with the file name. |

### Tests (`RoutePlannerAppTest`)

`formatTime`:

- `formatTime(59.4)` returns `59 s`.
- `formatTime(59.6)` returns `1 min 0 s`.
- `formatTime(258.57)` returns `4 min 19 s`.
- `formatTime(0)` returns `0 s`.

`run`: each test copies the example graph from `src/test/resources/example/` to a
temporary `data` folder. It calls `run` with output streams that the test can read.

- `"corner a" C` returns 0 and prints exactly the format above, with `+ wait 45 s` and the
  note. Standard error is empty.
- `S start` returns 0 and prints one stop and `Total: 0 m, 0 s`.
- `S D` returns 1 and prints the no-route message.
- `S NOWHERE` returns 1 and lists all 7 locations.
- One argument returns 1 and prints the usage line.
- A missing `locations.csv` returns 1 and prints `Cannot read` with its path.
- A bad row returns 1 and prints `paths.csv:2: unknown location id "BASCOMM"`.
- A `paths.csv` in Windows-1252 returns 1 and prints the UTF-8 message with the file name.

## Changes

- 2026-12-03: The scope is smaller for a five-minute walkthrough. The `--speed` and
  `--data` options, the exit code table and the `RouteFormatter` class are removed. The
  walking speed is now a constant in `RoutePlannerApp`. Every error exits with status 1.
  An unknown location now lists all locations, because the loader no longer requires
  unique names. Automated tests now cover only `formatTime`.
- 2026-12-04: Built `RoutePlannerApp`. `main` calls a package-private method
  `run(args, dataDir, out, err)` that returns the exit status. The data folder is a
  parameter, so a check by hand can use other data. `main` always passes `data`. Added a
  test for `formatTime(0)`, because the output for the same start and end uses it.
- 2026-12-04: Fixes after a mean-review. Before, an `IOException` that was not a
  `FileSystemException` printed only its message, for example `Cannot read Input length = 1`
  for a file that was not UTF-8. The loader now reports that case itself with the file name,
  and other `IOException`s name the data folder. Automated tests now cover `run`, so the
  checks by hand are no longer needed.
