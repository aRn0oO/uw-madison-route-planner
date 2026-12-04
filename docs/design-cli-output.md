# Design: Command-line interface and output

Status: built.
Depends on: `docs/design-csv-data-loader.md`, `docs/design-routing.md` and
`docs/design-graph-model.md`.

## Problem

The user runs the planner from a terminal. The user gives a start and an end. The
planner prints the stops along the route, the total distance and the estimated walking
time. Errors must be clear and must not show a Java stack trace.

## Technical Plan

- `RoutePlannerApp.main` reads two arguments, loads the data with `CsvLoader`, finds the
  route with `RouteFinder` and prints the result.
- Each argument is a location id or a location name. The match ignores upper and lower case.
- The walking speed is one package-private constant in `RoutePlannerApp`:
  `static final double WALKING_SPEED_MPS = 1.4`. `RoutePlannerApp` passes this constant
  to the `RouteFinder` constructor.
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

### Methods

- `public static void main(String[] args)` calls `run(args, Path.of("data"), System.out,
  System.err)`. If the status is not 0, `main` calls `System.exit` with the status.
- `static int run(String[] args, Path dataDir, PrintStream out, PrintStream err)` is
  package-private. It returns the exit status: 0 if it prints a route, 1 for an error.
- `static String formatTime(double seconds)` is package-private. See "Output format".

`run` does its work in this order:

1. It checks the number of arguments.
2. It loads the two data files from `dataDir`.
3. It matches the start argument, then the end argument.
4. It finds the route and prints it.

### Running the program

- Build: `mvn package` creates `target/route-planner.jar`. The jar manifest names
  `routeplanner.RoutePlannerApp` as the main class.
- Run from the project folder: `java -jar target/route-planner.jar <start> <end>`
- A name with spaces must be in quotes: `"Memorial Union"`.

### Matching a location

1. The program removes spaces at the start and the end of the argument with
   `String.trim()`.
2. If the argument equals a location id, ignoring case, the program uses that location.
3. If not, and the argument equals a location name, ignoring case, the program uses the
   first matching location in file order.
4. If neither matches, the program prints an error and lists all locations.

"File order" is the order of `CampusGraph.getLocations()`. The graph keeps the order in
which the loader added the locations, so this order is the order of `locations.csv`.

### Output format

Example for a route with a crossing:

```
Route from Memorial Union to Bascom Hall

 1. Memorial Union
      walk 120 m (1 min 26 s)
 2. Park St & Langdon St
      walk 200 m (2 min 23 s) + wait 30 s - crosses Langdon St - signal
 3. Bascom Hall

Total: 320 m, 4 min 19 s
```

Rules:

- Line 1 is `Route from <start name> to <end name>`. Line 2 is empty.
- Each stop line is `String.format("%2d. %s", number, name)`. The number starts at 1, and
  `%2d` puts a space before a number under 10.
- Under each stop except the last stop, one line describes the segment to the next stop.
  This line starts with 6 spaces.
- The segment line starts with `walk <distance> m (<walk time>)`. The walk time is
  `formatTime(distanceM / speed)`, without the delay.
- If the crossing delay is greater than 0, the line adds ` + wait <delay> s`. The delay
  is always in whole seconds, never in minutes. For example, a delay of 90 gives
  `+ wait 90 s`. The program checks the delay before it rounds, so a delay of 0.4 gives
  `+ wait 0 s`.
- If the note is not empty, the line adds ` - <note>`.
- After the last stop, one empty line follows. The last line is
  `Total: <distance> m, <time>`. The distance is `Route.totalDistanceM()`, rounded. The
  time is `formatTime(Route.totalTimeS())`. The program does not add up rounded segment
  values. So the rounded times on the segment lines can differ from the total by 1 or 2
  seconds. For example, the demo route has segment lines that add up to 213 s, but the
  total is 3 min 34 s, which is 214 s.
- The program rounds a distance or a delay with `Math.round`, so `x.5` rounds up.
- `formatTime` first rounds the seconds with `Math.round`. A time under 60 s has the
  format `<s> s`. A time of 60 s or more has the format `<m> min <s> s`.
- The program prints each line with `println`, so each line ends with the line separator
  of the system. The `Total` line also ends with a line separator.

If the start equals the end, the output has one stop and the line `Total: 0 m, 0 s`.

### Errors

For each error in this table, the program prints the message to standard error with
`println` and exits with status 1. It prints no stack trace and nothing to standard output.

The program does not catch other exceptions. For example, a bug in `RouteFinder` can
still show a stack trace.

| Case | Message |
|---|---|
| Not exactly two arguments | `Usage: java -jar target/route-planner.jar <start> <end>` |
| An unknown location | `Unknown location: "<argument>"`, then `Locations:`, then one line for each location in file order: two spaces, the id, two spaces and the name. The program does not pad the ids. `<argument>` is the argument exactly as the user gave it, before the program removes spaces. If both arguments are unknown, the program prints one `Unknown location` line for each argument, first the start argument and then the end argument. |
| No route exists | `No walking route found from <start name> to <end name>.` |
| A data file is missing or has no read permission (`FileSystemException`) | `Cannot read <file path>`. The path is `FileSystemException.getFile()`, for example `data/locations.csv`. |
| Another `IOException` | `Cannot read the data files in <data folder>: <exception message>`. The data folder is `dataDir` as `run` got it, for example `data`. |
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
- `S D` returns 1 and prints the no-route message. Standard output is empty.
- `S NOWHERE` returns 1. Standard error has 9 lines: the two header lines and one line for
  each of the 7 locations. The first location line is `  S  Start`.
- `NOWHERE ELSEWHERE` returns 1. Standard error has 10 lines: one `Unknown location` line
  for each argument, `Locations:` and the 7 location lines. Standard output is empty.
- One argument returns 1 and prints the usage line.
- A missing `locations.csv` returns 1. Standard error is exactly `Cannot read ` and the
  path `dataDir.resolve("locations.csv")`.
- A bad row returns 1 and prints `paths.csv:2: unknown location id "BASCOMM"`. The test
  replaces `paths.csv` with the header and the row `S,BASCOMM,50,0,true,`.
- A `paths.csv` that is not UTF-8 returns 1 and prints the UTF-8 message with the file
  name. The test writes the header and the row `S,A,140,0,true,café` in ISO-8859-1. The
  `é` makes the file invalid UTF-8.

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
- 2026-12-04: Fixes after a goldfish test. The spec now gives the signatures of `main`,
  `run` and `formatTime`, the order of the work in `run` and the exact output format: the
  header line, the `%2d` stop numbers, the indent, the wait in whole seconds, the totals
  and the rounding. The location list is in file order on standard error. The spec now
  says that the program does not catch unexpected exceptions, and how the error tests
  create their data. No code changed. A second goldfish test asked for more rules. The
  spec now says that the unknown-location message uses the argument as the user gave it,
  that the wait check comes before rounding, that errors use `println`, which method
  removes spaces, and what the missing-file test checks.
- 2026-12-04: Mean-review items 9 and 14. If both arguments are unknown, the error now
  names both. The spec now explains that the segment lines can differ from the total by 1
  or 2 seconds, because each line is rounded separately.
