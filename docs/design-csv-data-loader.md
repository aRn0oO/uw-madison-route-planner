# Design: CSV data and loader

Status: approved design, not built yet.
Depends on: `docs/design-graph-model.md`.

## Problem

The campus data is collected by hand. The program reads the data from two CSV files and
builds a `CampusGraph`. A bad row must stop the program with a clear message. The message
must name the file and the line number.

## Technical Plan

- Two files: `data/locations.csv` and `data/paths.csv`.
- `CsvLoader` reads the files with the Java standard library. It does not use a CSV library.
- At the first bad row, the loader throws `IllegalArgumentException`. The message names
  the file, the line number and the problem. The program does not use partial data.
- A bidirectional row creates two directed segments: the segment and its reverse.

## Alternatives

- **Skip a bad row and warn.** Rejected. A missing segment can change a route. The user
  can miss the warning, and then the route is wrong without a clear sign.
- **Collect all errors before stopping.** Rejected for version 1. This method is useful
  for a large data set. The campus data has only about 20 rows.
- **A CSV library.** Rejected. The data format is simple, and the project uses no
  dependencies outside JUnit.
- **Quoted CSV fields.** Rejected. Only the note can contain a comma, and the note is the
  last column. See the parsing rules.

## Detailed Implementation

### Ownership

Claude writes `CsvLoader` and the tests. The loader calls the `CampusGraph` methods that
the owner writes.

### General file rules

- The encoding is UTF-8.
- Line 1 is the header. The loader skips line 1 and does not check it.
- The loader ignores an empty line.
- The loader removes spaces at the start and the end of each field.
- Line numbers start at 1 and count every line, including the header and empty lines.

### `locations.csv`

Header: `id,name,type`

The loader splits each line at every comma. A row must have exactly 3 fields. A name
must not contain a comma.

| Field | Rule |
|---|---|
| `id` | Not empty. Only letters, digits and `_`. Unique in the file. |
| `name` | Not empty. |
| `type` | `building` or `intersection`. The check ignores upper and lower case. |

Example row: `MEM_UNION,Memorial Union,building`

### `paths.csv`

Header: `from_id,to_id,distance_m,crossing_delay_s,bidirectional,note`

The loader splits each line into a maximum of 6 fields: `line.split(",", 6)`. The sixth
field is the note, and the note can contain commas. A row with 5 fields has an empty note.

| Field | Rule |
|---|---|
| `from_id` | An id from `locations.csv`. |
| `to_id` | An id from `locations.csv`. |
| `distance_m` | A finite decimal number greater than 0. The walking distance in meters. |
| `crossing_delay_s` | A finite decimal number, 0 or more. The average wait at a crossing in seconds. Use `0` if the segment has no crossing. |
| `bidirectional` | `true` or `false`. The check ignores upper and lower case. |
| `note` | Free text. Can be empty. |

Example row: `PARK_LANGDON,BASCOM,200,30,true,crosses Langdon St, signal`

### Errors

The loader stops at the first error. It throws `IllegalArgumentException` with this message
format: `<file name>:<line number>: <problem>`.
Example: `paths.csv:7: unknown location id "BASCOMM"`.

The loader checks for these problems:

- The wrong number of fields.
- An unknown location id in `paths.csv`.
- A distance of 0 or less.
- A negative crossing delay.
- A value that is not a valid number, type or `true`/`false`.
- A duplicate location id. `CampusGraph.addLocation` throws an exception for this
  problem. The loader catches it and throws a new exception with the file name and the
  line number.

If a file does not exist or cannot be read, the loader throws `IOException`.

### `CsvLoader` (class)

- `static CampusGraph load(Path locationsFile, Path pathsFile) throws IOException`
- The method reads `locationsFile` first and then `pathsFile`.

### Collecting the campus data

The project owner collects the data for `data/`.

- Use 8 to 12 locations and about 12 to 18 path rows.
- Choose an area with at least one crossing where a detour is faster. Without that
  crossing, the demo shows nothing that the shortest-distance route does not also show.
- Measure distances with the measure tool of an online map. Round to the nearest meter.
- Time a few waits at each crossing and use the average. Do not use the longest wait.
- Use `type=intersection` for a corner or a path junction where routes meet.

### Tests (`CsvLoaderTest`)

Write the test files to a temporary directory with JUnit `@TempDir`.

- Valid files load. A bidirectional row creates two segments. A row with
  `bidirectional=false` creates one segment.
- The `type` and `bidirectional` checks ignore upper and lower case.
- A note with a comma keeps the full text.
- A row with 5 fields in `paths.csv` has an empty note.
- The loader removes spaces around each field.
- Each of these problems throws `IllegalArgumentException` with the correct file name
  and line number:
  - an unknown id
  - a distance of 0
  - a negative delay
  - the wrong number of fields in either file
  - text in a number column
  - `NaN` in a number column
  - `bidirectional=yes`
  - a duplicate location id
  - an unknown type
- Empty lines do not cause errors, but they count in the line numbers.
- A missing locations file or paths file throws `IOException`.

## Changes

- 2026-12-03: The scope is smaller for a five-minute walkthrough. The loader now stops at
  the first error with `IllegalArgumentException`. `CsvFormatException` and the list of
  all errors are removed. The `lat` and `lon` columns, the header check, `#` comment lines
  and the unique-name check are removed. The rule `from_id` not equal to `to_id` is
  removed. The data collection rules now give a target size.
- 2026-12-03: Built `CsvLoader`. A number must also be finite, so the loader rejects
  `NaN` and `Infinity`. Without this rule, a `NaN` delay passes the "0 or more" check.
  The test list now describes the 19 tests that exist.
