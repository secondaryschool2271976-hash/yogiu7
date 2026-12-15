# Every _answer call site, classified (duel_harness.gd, harness 2cd076f)

The 4th argument is REQUIRED and has no default: every site below had to choose.

| line | class | value | src | drive argument |
|---|---|---|---|---|
| 6166 | ANSWER | `int(_ju_ans)` | `""` | `false` |
| 7926 | ANSWER | `ca_val` | `""` | `false` |
| 7991 | ANSWER | `int(act["answer_now"])` | `""` | `false` |
| 8064 | ANSWER | `jv3` | `""` | `false` |
| 8150 | ANSWER | `nf_val` | `""` | `false` |
| 8509 | DRIVE | `int(act.get("play_dlg", 1))` | `""` | `not act.has("play_dlg")` |
| 8964 | ANSWER | `int(act.get("dlg_ans", 1))` | `"dlg_ans"` | `false` |
| 9158 | ANSWER | `ssval` | `""` | `false` |
| 9260 | DRIVE | `int(act.get("jdlg", 1))` | `""` | `not act.has("jdlg")` |
| 9329 | DRIVE | `int(act.get("jdlg", 1))` | `""` | `not act.has("jdlg")` |
| 9529 | ANSWER | `ta` | `""` | `false` |
| 9552 | ANSWER | `int(act["dlg_answer"])` | `"dlg_answer"` | `false` |
| 9563 | ANSWER | `int(act["dlg_answer"])` | `"dlg_answer"` | `false` |
| 9608 | DRIVE | `int(act.get("dlg_answer", 1))` | `""` | `not act.has("dlg_answer")` |
| 9686 | DRIVE | `int(act.get("answer", 1))` | `""` | `not act.has("answer")` |
| 9692 | DRIVE | `int(act.get("answer", 1))` | `""` | `not act.has("answer")` |
| 9977 | ANSWER | `int(act["answer"])` | `""` | `false` |
| 9983 | ANSWER | `int(act["answer"])` | `""` | `false` |
| 9991 | ANSWER | `int(act["dlg_answer"])` | `"dlg_answer"` | `false` |
| 10106 | ANSWER | `int(pjans)` | `""` | `false` |
| 10781 | ANSWER | `int(act["dlg_ans"])` | `"dlg_ans"` | `false` |
| 10828 | DRIVE | `int(act.get("jdlg", 1))` | `""` | `not act.has("jdlg")` |
| 10986 | ANSWER | `jc_val` | `"answers"` | `false` |
| 11004 | ANSWER | `jc_dv` | `"answers"` | `false` |
| 11020 | ANSWER | `jc_sv` | `"answers"` | `false` |
| 11125 | ANSWER | `jb_val` | `"answers"` | `false` |
| 11229 | ANSWER | `int(_at["val"])` | `"answers"` | `false` |
| 11245 | ANSWER | `int(act["dlg_ans"])` | `"dlg_ans"` | `false` |
| 12251 | ANSWER | `bp_ans3` | `""` | `false` |
| 12253 | ANSWER | `int(step["dlg_ans"])` | `""` | `false` |
| 13709 | DRIVE | `_da_val` | `""` | `not _da_declared` |
| 13714 | DRIVE | `int(stp.get("bp_ans", 0))` | `""` | `not stp.has("bp_ans")` |
| 13716 | ANSWER | `int(stp["dlg_ans"])` | `"dlg_ans"` | `false` |
| 13889 | ANSWER | `cy_ans` | `""` | `false` |
| 13908 | DRIVE | `1 if wk in win_kinds else 0` | `""` | `not stp.has("win_kinds")` |
| 13913 | DRIVE | `int(stp.get("end_ans", 1))` | `""` | `not stp.has("end_ans")` |
| 13919 | DRIVE | `int(stp.get("bp_ans", 0))` | `""` | `not stp.has("bp_ans")` |
| 13933 | ANSWER | `da_val` | `""` | `false` |
| 13935 | ANSWER | `int(da_v)` | `""` | `false` |
| 14095 | ANSWER | `int(stp["dlg_ans"])` | `"dlg_ans"` | `false` |
| 14231 | ANSWER | `dacc` | `""` | `false` |
| 14304 | ANSWER | `int(stp["dlg_ans"])` | `"dlg_ans"` | `false` |
| 14496 | DRIVE | `int(stp.get("dlg_ans", 1))` | `""` | `not stp.has("dlg_ans")` |
| 14521 | DRIVE | `int(stp.get("dlg_ans", 1))` | `""` | `not stp.has("dlg_ans")` |
| 15498 | ANSWER | `dans` | `""` | `false` |
| 16249 | ANSWER | `int(act["dlg_ans"])` | `""` | `false` |
| 18325 | ANSWER | `_yes` | `""` | `false` |
| 19121 | ANSWER | `a` | `""` | `false` |
| 19901 | ANSWER | `int(flow["dlg_ans"])` | `""` | `false` |
| 20480 | ANSWER | `_dyes` | `""` | `false` |
| 20495 | ANSWER | `0` | `""` | `false` |
| 20503 | ANSWER | `1` | `""` | `false` |
| 20541 | ANSWER | `a` | `""` | `false` |
| 20622 | ANSWER | `int(stp["bp_ans"])` | `"bp_ans"` | `false` |
| 20640 | ANSWER | `answer` | `"answers"` | `false` |

DRIVE = 14, ANSWER = 41, total = 55.
