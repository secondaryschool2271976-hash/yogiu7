# Counter agreement audit: does a red charge the bucket its message names? (2026-12-07)

Base: build-100 tip **b001b60d**, harness `tests/duel_harness/duel_harness.gd` md5
**8dd8c3c375db27062be91ae8c65d9a6d**, 12780 lines. Findings only: nothing in the harness was changed.

Question: the trailer already separates `failed`, `guards`, `not_measurable`, `blocked_by_engine`, `not_judgeable`
and the VOID/UNMEASURED lists. So for every site that can charge a failure, **does it charge the counter its own
message names?** The answer below is a list of sites, not a count.

## Correction to the earlier number

The mirror audit published "253 sites charge `failures += 1`". That figure came from a regex that also matched
`guard_failures += 1`. Corrected:

| counter | sites |
| --- | --- |
| `failures += 1` | **160** |
| `guard_failures += 1` | **93** |
| union (what 253 measured) | 253 |

The conclusion does not change and gets sharper: the sites that print an instrument message are **38 of 160**, and
**5 of those 38** charge a dedicated bucket.

## Method

1. Every line matching `(?<![a-z_])failures \+= 1` is a site (160).
2. For each site, the message is the nearest `print`/`printerr` literal within 12 lines in either direction, reduced
   to its leading ALL-CAPS token (`!! HARNESS`, `!! BOARD NOT LOADED`, `!! NOT MEASURABLE ON THIS ENGINE`, ...).
3. A site "charges a dedicated bucket" when `not_measurable`, `not_judgeable`, `blocked_by_engine`, `_control_holes`,
   `_stalled_cells`, `_aborted`, `_wrong_dialect` or `_unasserted` is incremented or appended within 5 lines above or
   5 below.
4. A site is an **instrument site** when its message token names the harness, the fixture, the engine, the mode, the
   setup or the cell's bookkeeping rather than the card.

Limits of the method, stated so nobody over-reads it: a message can belong to a neighbouring site (the window is
heuristic); a site whose message is built by a helper is counted as `NO MESSAGE`; and array buckets
(`_stalled_cells`, `_aborted`, `_unasserted`, `_wrong_dialect`, `_headless_prompt_cells`) are appended to rather than
incremented, so "0 `+= 1`" is not evidence that a bucket is unused.

## Result

| | sites |
| --- | --- |
| `failures += 1` total | 160 |
| with an instrument message | 38 |
| instrument sites that charge a dedicated bucket | **5** |
| instrument sites that charge only `failures` (+ usually `guard_failures`) | **33** |
| sites that charge `failures` with no message at all | 2 |

The five that agree: `!! NOT MEASURABLE ON THIS ENGINE` at :4870, :5475, :7265 (charge `not_measurable` and also
`failures`), and `!! CONTROL HOLE` at :10369, :10396 (charge `_control_holes` and also `failures`).

## The list: 33 instrument sites that charge the wrong counter

Registry / identity, where nothing about a card was ever read:
- :358 `ACT KIND REGISTRY UNAVAILABLE`, :393 `KEY REGISTRY UNAVAILABLE`, :1583 `HARNESS IDENTITY UNAVAILABLE`,
  :427 `UNKNOWN`, :736 and :902 (no message at all).

Fixture shape, where the fixture is wrong and the card is untouched:
- :1872 `UNKNOWN SCENARIO KEY`, :1941 `UNKNOWN KEY`, :2075 `UNREAD DECLARATION`, :3418 `UNKNOWN ACT KIND`,
  :6849 `UNKNOWN STEP OP`, :2852 `UNKNOWN CARD`.

Harness key handling:
- :441, :2536, :2541, :2631, :2640, :2667, :2679, :8075, :8082 (`!! HARNESS`: a key the act kind does not honour, a
  deck cap that dropped declared cards, a Joey placement that cannot be translated, a dialog key that would get the
  default).

Mode and engine:
- :2511 `ENGINE MODE MISMATCH`, :9831 and :9849 `MODE MISMATCH`, :11523 `CORE_NET MODE MISMATCH`.

Bookkeeping:
- :2033 `PROMPT LEFT OPEN`, :2158 and :2163 `NOTHING ASSERTED`, :7749 and :11832 `PUMP`, :10067 `PUMP GAP`.

Setup:
- :9686, :9693, :9713, :9722 `BOARD NOT LOADED`.

Every one of these prints a sentence that already says the card is not the subject, and every one moves `failed`,
which is the number a lane reads first.

## The two silent sites

:736 and :902 charge `failures += 1` and print no message of their own; their message is built by a caller. A red
with no line of its own cannot be quoted, which is the same defect as a green with no claim.

## A second finding: two mechanisms for one idea

`not_judgeable` is not a site counter at all. It is assigned per cell (`_cell_bucket(_sc_name, "not_judgeable")` at
:2123) and counted from the bucket table (:8779, :9221). So the trailer mixes two systems:

1. **site counters** - `failures`, `guard_failures`, `not_measurable`, `_control_holes` - incremented where the
   event happens, which is why 33 instrument sites pollute `failed`;
2. **per-cell buckets** - `not_judgeable`, `no_declared_claim`, `rejected`, `passed` - assigned once per cell with a
   documented precedence (`not_judgeable > no_declared_claim > rejected > passed`, :2177).

The per-cell mechanism is the one that agrees with its own name. The site counters are the ones that leak. That is
the whole finding: **the rig already has a bucket system that works, and the failure counter is the part that never
joined it.**

## What a fix would look like (not built here)

A site that prints `NOT MEASURABLE`, `BOARD NOT LOADED`, `MODE MISMATCH`, `UNKNOWN *`, `PUMP GAP`, `PROMPT LEFT OPEN`
or `!! HARNESS` charges its own bucket and does not touch `failed`. `failed` then means one thing: a claim about a
card was evaluated and did not hold. Everything else is UNMEASURED, and the trailer already has places to put it.
