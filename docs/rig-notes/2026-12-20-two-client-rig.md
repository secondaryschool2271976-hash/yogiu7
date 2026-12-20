# The two-client rig: what it costs, and how it lies to you if you do not know

Measured 2026-12-20 by the duel-stability lane on /tmp/c2543 (tip 8ea5b07e). No product code changed
in this pass; every line below is a rig fact.

## 1. The design is 800x600 and a headless client does not get it

TOUCHMAP design=(227.0, 504.0) window=(227.0, 504.0) win_size=(64, 64)

A headless Godot client reports a 64x64 window and IGNORES --resolution 540x960. The scene's own
layout, the phase plates included, is laid out at the project design size, 800x600 (not the 540x960
the phone uses). _touch in tests/duel_harness/net_client.gd therefore sets the window to the design
size before the first tap and maps design points into it:

WINSIZE set=(800, 600) design=(800.0, 600.0)

Anyone setting this rig up next will reach for 540x960 because that is what the phone uses, and get
a window that does not match the coordinates the scene reads.

## 2. Pairing is fragile: the host gives the guest about ten seconds

_begin_grace (scenes/duel/normal_duel.gd:2395) starts a countdown from 10 once the host's scene is
up, and a cold guest takes 25-40 s to reach its own scene (asset and patch checks). The host then
declares the peer gone:

scene f=28 grace=true shown=9 ... peer_left=timeout

Two runs died that way on 2026-12-20 (ar, at): both sides ended with lp0=0 lp1=0, the duel never
started, and every driver line in them reads as "the client does nothing". It is a pairing failure,
not a product result. A retry with warm caches paired on the first try (au, av).

## 3. A tap through the mobile pointer has never reached the scene

PRESSDBG role=guest f=418 bits=00 held=00 phseen=-1 seen_pos=(0.0, 0.0) ptr=(0.0, -100.0)

Through a whole press-and-release sent as an InputEventScreenTouch to Game._mobile_pointer._input,
neither seam moved: _press_bits stayed 00 and the scene's own _pointer_pos stayed at its default
(0,-100). The plate hit-test was fine at the same moment (see 4), so this is delivery, not geometry.

Setting _pointer_pos and pushing an InputEventMouseButton straight into the viewport moves both
witnesses, which is the seam to use for any plate press from now on (see 6).

## 4. The phase plates are hit-testable even headless

PLATE role=guest f=91 busy=false ph=-1 hov=0 dlg=0 list=0 menu=false p0=0 p1=1 p2=2 p3=3 p4=4 p5=5
PHASEMASK role=guest f=61 null=false size=80x180

_phase_hover_at resolves all six plates at their drawn centres (PHASE_ORIGIN (207,49), PHASE_STEP 82,
PHASE_CELL (40,90)) and the alpha mask yugi/duel/phase/pha_s_dr.png loads in a headless client. So a
plate press can be aimed and checked without a rendering loop.

A plate press needs two things at the same pointer position: _press_bits & 0x200 (set only from an
InputEventMouseButton, normal_duel.gd:1321-1322) and a plate seen within PHASE_PRESS_GRACE_FRAMES := 3
(:30, paired at :899).

## 5. THE ACTUAL BLOCKER ON EVERY EARLIER RUN: the guest has the patch-refusal modal up

PRESSDBG role=guest f=418 ... ptr=(227.0, 504.0) age=1 grace=3 rootdlg=true chatcov=false

With the pointer arriving and the plate seen, the press still did not land, because
normal_duel.gd:1314 is `if Game.has_active_root_dialog(): return` and game.gd:377 counts the patch
notice as a root dialog (`if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible(): return
true`). The guest's own startup log says which notice:

PATCHFETCH state=error reason=base_version_mismatch want=105.0 have=0
PATCHBOOT dialog_shown refusal reason=base_version_mismatch

The refusal is cached in the patch dir (refusal_reported.txt), so it comes back on every run. Hiding
it in the rig is one call and it stays hidden for the run:

var pb := get_node_or_null("/root/PatchBoot")
pb.get("_dialog").visible = false
pb.set("_dialog_shown", false)
-> NOTICE cleared visible_now=false rootdlg_now=false

Product note, unclaimed as a defect: while that modal is up, NO duel input lands at all. A player
whose patch was refused sits in a duel that ignores every tap, and nothing on screen says why.

## 6. The plate press that works, and what it bought

Sequence per tap (net_client.gd, state 8 of the attack driver):
1. scene.set("_pointer_pos", plate_centre) - arms the hover, PHASE_ORIGIN + (0, PHASE_STEP*k) plus
   half of PHASE_CELL, so the END plate is (227, 504).
2. 8 frames later: push an InputEventMouseButton (LEFT, pressed) into get_viewport(), THEN set
   _pointer_pos back to the plate centre. The push alone leaves _pointer_pos at the event coordinate
   after the canvas transform (measured (2837.5, 6200.0)), so the consuming frame sees phase_hover
   -1 and the engine gets a click on nothing.
3. 3 frames later: the same for the release.

Result on the guest (run ay):

END-TURN release turn=0a ph=5
WAIT-TURN turn=0a ph=5 wp=true saw_leave=true
WAIT-TURN turn=01 ph=0 wp=false

and on the host, for the first time in this lane:

WAIT-SUMMON hand=6 field=[] lp_own=8000 lp_peer=8000 wp=true ph=1

So the turn handover works once a plate press is actually delivered, and the host reaches its own
main phase 1. The host then ended its turn on its own driver logic (NO-SUMMON-CARD, because it was
asked to summon a Trap) - a driver choice, not a product result.

## 7. Driving a Set from the host in a LAN duel

`--scenario=setact` does nothing under `--rig=scene`. Two reasons, both measured 2026-12-20:
1. the scenario loader refuses a fixture in a LAN duel - `Escenario ignorado en el duelo LAN`;
2. `_script_input`, which is the only caller of `_setact` (net_client.gd:712), runs from `_run()`'s
   frame loop, and `--rig=scene` takes the `_run_scene` branch at net_client.gd:104 instead.

The harness now calls `_setact(frames)` from `_run_scene` when `--scenario=setact` and the client is
the driver (`--driver=host`; `_is_driver()` is `role == _arg("driver", "guest")`, so a host driver
must be named). The hook is in place and had not yet been seen to log: the runs after it were cut
short by pairing or by the frame budget, not by the hook.

Budget for that run, from the same evening's numbers: the host draws at roughly 8 fps with
`--disable-render-loop`, so its own main phase (about f=750 in run ay) is 90 s of wall time, while
the headless guest runs its frame count at several hundred fps - a guest given 14000 frames is gone
in 28 s. The guest needs a frame count that keeps it alive for the host's whole run (tens of
thousands), or the guest must be told to idle instead of exiting.
