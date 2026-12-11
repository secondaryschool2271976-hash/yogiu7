#!/bin/sh
# Build the missing-frame packs the frame-missing cells need.
#
# The cells do NOT remove frames themselves: each takes --data=DIR, and the pack in that
# directory is what is missing. Run against an intact pack and every cell's control ("the
# frame this run removed really is null") fails by design - a control, not the fix.
#
# usage: build_missing_frame_packs.sh BASE_PACK OUT_DIR
#   BASE_PACK is the intact extracted pack the game runs from, e.g. /tmp/dataext/data or
#   /tmp/data: a directory holding yugi/, kaiba/, joey/, common/ and the json manifests.
# Each pack is a full copy with the listed files truncated to 0 bytes, never deleted:
# Assets.exists() must stay true so texture() returns null, which is the shape under test.
set -e
BASE=${1:?usage: build_missing_frame_packs.sh BASE_PACK OUT_DIR}
OUT=${2:?usage: build_missing_frame_packs.sh BASE_PACK OUT_DIR}
mkdir -p "$OUT"
mk() { rm -rf "$OUT/$1"; cp -a "$BASE" "$OUT/$1"; }
zero() { p=$1; shift; for f in "$@"; do : > "$OUT/$p/$f"; done; }

# pdata_ms (15 files)
mk pdata_ms
zero pdata_ms \
  joey/title/menu_e_d_ani1.webp \
  joey/title/menu_f_d_ani1.webp \
  joey/title/menu_g_d_ani1.webp \
  joey/title/menu_i_d_ani1.webp \
  joey/title/menu_s_d_ani1.webp \
  kaiba/title/menu_e_d_ani1.webp \
  kaiba/title/menu_f_d_ani1.webp \
  kaiba/title/menu_g_d_ani1.webp \
  kaiba/title/menu_i_d_ani1.webp \
  kaiba/title/menu_s_d_ani1.webp \
  yugi/title/menu_e_d_ani1.webp \
  yugi/title/menu_f_d_ani1.webp \
  yugi/title/menu_g_d_ani1.webp \
  yugi/title/menu_i_d_ani1.webp \
  yugi/title/menu_s_d_ani1.webp

# pdata_mb_a (15 files)
mk pdata_mb_a
zero pdata_mb_a \
  joey/duel/match/match_bord_e.webp \
  joey/duel/match/match_bord_f.webp \
  joey/duel/match/match_bord_g.webp \
  joey/duel/match/match_bord_i.webp \
  joey/duel/match/match_bord_s.webp \
  kaiba/duel/match/match_bord_e.webp \
  kaiba/duel/match/match_bord_f.webp \
  kaiba/duel/match/match_bord_g.webp \
  kaiba/duel/match/match_bord_i.webp \
  kaiba/duel/match/match_bord_s.webp \
  yugi/duel/match/match_bord_e.webp \
  yugi/duel/match/match_bord_f.webp \
  yugi/duel/match/match_bord_g.webp \
  yugi/duel/match/match_bord_i.webp \
  yugi/duel/match/match_bord_s.webp

# pdata_mb_b (54 files)
mk pdata_mb_b
zero pdata_mb_b \
  joey/duel/match/match_DRAW_* \
  joey/duel/match/match_LOSE_* \
  joey/duel/match/match_WIN_* \
  joey/duel/match/match_draw_e.webp \
  joey/duel/match/match_draw_f.webp \
  joey/duel/match/match_draw_g.webp \
  joey/duel/match/match_draw_i.webp \
  joey/duel/match/match_draw_s.webp \
  joey/duel/match/match_lose_e.webp \
  joey/duel/match/match_lose_f.webp \
  joey/duel/match/match_lose_g.webp \
  joey/duel/match/match_lose_i.webp \
  joey/duel/match/match_lose_s.webp \
  joey/duel/match/match_win_e.webp \
  joey/duel/match/match_win_f.webp \
  joey/duel/match/match_win_g.webp \
  joey/duel/match/match_win_i.webp \
  joey/duel/match/match_win_s.webp \
  kaiba/duel/match/match_DRAW_* \
  kaiba/duel/match/match_LOSE_* \
  kaiba/duel/match/match_WIN_* \
  kaiba/duel/match/match_draw_e.webp \
  kaiba/duel/match/match_draw_f.webp \
  kaiba/duel/match/match_draw_g.webp \
  kaiba/duel/match/match_draw_i.webp \
  kaiba/duel/match/match_draw_s.webp \
  kaiba/duel/match/match_lose_e.webp \
  kaiba/duel/match/match_lose_f.webp \
  kaiba/duel/match/match_lose_g.webp \
  kaiba/duel/match/match_lose_i.webp \
  kaiba/duel/match/match_lose_s.webp \
  kaiba/duel/match/match_win_e.webp \
  kaiba/duel/match/match_win_f.webp \
  kaiba/duel/match/match_win_g.webp \
  kaiba/duel/match/match_win_i.webp \
  kaiba/duel/match/match_win_s.webp \
  yugi/duel/match/match_DRAW_* \
  yugi/duel/match/match_LOSE_* \
  yugi/duel/match/match_WIN_* \
  yugi/duel/match/match_draw_e.webp \
  yugi/duel/match/match_draw_f.webp \
  yugi/duel/match/match_draw_g.webp \
  yugi/duel/match/match_draw_i.webp \
  yugi/duel/match/match_draw_s.webp \
  yugi/duel/match/match_lose_e.webp \
  yugi/duel/match/match_lose_f.webp \
  yugi/duel/match/match_lose_g.webp \
  yugi/duel/match/match_lose_i.webp \
  yugi/duel/match/match_lose_s.webp \
  yugi/duel/match/match_win_e.webp \
  yugi/duel/match/match_win_f.webp \
  yugi/duel/match/match_win_g.webp \
  yugi/duel/match/match_win_i.webp \
  yugi/duel/match/match_win_s.webp

# pdata_mb_c (56 files)
mk pdata_mb_c
zero pdata_mb_c \
  joey/duel/match/cwin_m_e.webp \
  joey/duel/match/cwin_m_f.webp \
  joey/duel/match/cwin_m_g.webp \
  joey/duel/match/cwin_m_i.webp \
  joey/duel/match/cwin_m_s.webp \
  joey/duel/match/draw_m_e.webp \
  joey/duel/match/draw_m_f.webp \
  joey/duel/match/draw_m_g.webp \
  joey/duel/match/draw_m_i.webp \
  joey/duel/match/draw_m_s.webp \
  joey/duel/match/lose_m_* \
  joey/duel/match/pwin_m_e.webp \
  joey/duel/match/pwin_m_f.webp \
  joey/duel/match/pwin_m_g.webp \
  joey/duel/match/pwin_m_i.webp \
  joey/duel/match/pwin_m_s.webp \
  kaiba/duel/match/cwin_m_e.webp \
  kaiba/duel/match/cwin_m_f.webp \
  kaiba/duel/match/cwin_m_g.webp \
  kaiba/duel/match/cwin_m_i.webp \
  kaiba/duel/match/cwin_m_s.webp \
  kaiba/duel/match/draw_m_e.webp \
  kaiba/duel/match/draw_m_f.webp \
  kaiba/duel/match/draw_m_g.webp \
  kaiba/duel/match/draw_m_i.webp \
  kaiba/duel/match/draw_m_s.webp \
  kaiba/duel/match/lose_m_e.webp \
  kaiba/duel/match/lose_m_f.webp \
  kaiba/duel/match/lose_m_g.webp \
  kaiba/duel/match/lose_m_i.webp \
  kaiba/duel/match/lose_m_s.webp \
  kaiba/duel/match/pwin_m_e.webp \
  kaiba/duel/match/pwin_m_f.webp \
  kaiba/duel/match/pwin_m_g.webp \
  kaiba/duel/match/pwin_m_i.webp \
  kaiba/duel/match/pwin_m_s.webp \
  yugi/duel/match/cwin_m_e.webp \
  yugi/duel/match/cwin_m_f.webp \
  yugi/duel/match/cwin_m_g.webp \
  yugi/duel/match/cwin_m_i.webp \
  yugi/duel/match/cwin_m_s.webp \
  yugi/duel/match/draw_m_e.webp \
  yugi/duel/match/draw_m_f.webp \
  yugi/duel/match/draw_m_g.webp \
  yugi/duel/match/draw_m_i.webp \
  yugi/duel/match/draw_m_s.webp \
  yugi/duel/match/lose_m_e.webp \
  yugi/duel/match/lose_m_f.webp \
  yugi/duel/match/lose_m_g.webp \
  yugi/duel/match/lose_m_i.webp \
  yugi/duel/match/lose_m_s.webp \
  yugi/duel/match/pwin_m_e.webp \
  yugi/duel/match/pwin_m_f.webp \
  yugi/duel/match/pwin_m_g.webp \
  yugi/duel/match/pwin_m_i.webp \
  yugi/duel/match/pwin_m_s.webp

# pdata_mb_all (125 files)
mk pdata_mb_all
zero pdata_mb_all \
  joey/duel/match/cwin_m_e.webp \
  joey/duel/match/cwin_m_f.webp \
  joey/duel/match/cwin_m_g.webp \
  joey/duel/match/cwin_m_i.webp \
  joey/duel/match/cwin_m_s.webp \
  joey/duel/match/draw_m_e.webp \
  joey/duel/match/draw_m_f.webp \
  joey/duel/match/draw_m_g.webp \
  joey/duel/match/draw_m_i.webp \
  joey/duel/match/draw_m_s.webp \
  joey/duel/match/lose_m_* \
  joey/duel/match/match_DRAW_* \
  joey/duel/match/match_LOSE_* \
  joey/duel/match/match_WIN_* \
  joey/duel/match/match_bord_e.webp \
  joey/duel/match/match_bord_f.webp \
  joey/duel/match/match_bord_g.webp \
  joey/duel/match/match_bord_i.webp \
  joey/duel/match/match_bord_s.webp \
  joey/duel/match/match_draw_e.webp \
  joey/duel/match/match_draw_f.webp \
  joey/duel/match/match_draw_g.webp \
  joey/duel/match/match_draw_i.webp \
  joey/duel/match/match_draw_s.webp \
  joey/duel/match/match_lose_e.webp \
  joey/duel/match/match_lose_f.webp \
  joey/duel/match/match_lose_g.webp \
  joey/duel/match/match_lose_i.webp \
  joey/duel/match/match_lose_s.webp \
  joey/duel/match/match_win_e.webp \
  joey/duel/match/match_win_f.webp \
  joey/duel/match/match_win_g.webp \
  joey/duel/match/match_win_i.webp \
  joey/duel/match/match_win_s.webp \
  joey/duel/match/pwin_m_e.webp \
  joey/duel/match/pwin_m_f.webp \
  joey/duel/match/pwin_m_g.webp \
  joey/duel/match/pwin_m_i.webp \
  joey/duel/match/pwin_m_s.webp \
  kaiba/duel/match/cwin_m_e.webp \
  kaiba/duel/match/cwin_m_f.webp \
  kaiba/duel/match/cwin_m_g.webp \
  kaiba/duel/match/cwin_m_i.webp \
  kaiba/duel/match/cwin_m_s.webp \
  kaiba/duel/match/draw_m_e.webp \
  kaiba/duel/match/draw_m_f.webp \
  kaiba/duel/match/draw_m_g.webp \
  kaiba/duel/match/draw_m_i.webp \
  kaiba/duel/match/draw_m_s.webp \
  kaiba/duel/match/lose_m_e.webp \
  kaiba/duel/match/lose_m_f.webp \
  kaiba/duel/match/lose_m_g.webp \
  kaiba/duel/match/lose_m_i.webp \
  kaiba/duel/match/lose_m_s.webp \
  kaiba/duel/match/match_DRAW_* \
  kaiba/duel/match/match_LOSE_* \
  kaiba/duel/match/match_WIN_* \
  kaiba/duel/match/match_bord_e.webp \
  kaiba/duel/match/match_bord_f.webp \
  kaiba/duel/match/match_bord_g.webp \
  kaiba/duel/match/match_bord_i.webp \
  kaiba/duel/match/match_bord_s.webp \
  kaiba/duel/match/match_draw_e.webp \
  kaiba/duel/match/match_draw_f.webp \
  kaiba/duel/match/match_draw_g.webp \
  kaiba/duel/match/match_draw_i.webp \
  kaiba/duel/match/match_draw_s.webp \
  kaiba/duel/match/match_lose_e.webp \
  kaiba/duel/match/match_lose_f.webp \
  kaiba/duel/match/match_lose_g.webp \
  kaiba/duel/match/match_lose_i.webp \
  kaiba/duel/match/match_lose_s.webp \
  kaiba/duel/match/match_win_e.webp \
  kaiba/duel/match/match_win_f.webp \
  kaiba/duel/match/match_win_g.webp \
  kaiba/duel/match/match_win_i.webp \
  kaiba/duel/match/match_win_s.webp \
  kaiba/duel/match/pwin_m_e.webp \
  kaiba/duel/match/pwin_m_f.webp \
  kaiba/duel/match/pwin_m_g.webp \
  kaiba/duel/match/pwin_m_i.webp \
  kaiba/duel/match/pwin_m_s.webp \
  yugi/duel/match/cwin_m_e.webp \
  yugi/duel/match/cwin_m_f.webp \
  yugi/duel/match/cwin_m_g.webp \
  yugi/duel/match/cwin_m_i.webp \
  yugi/duel/match/cwin_m_s.webp \
  yugi/duel/match/draw_m_e.webp \
  yugi/duel/match/draw_m_f.webp \
  yugi/duel/match/draw_m_g.webp \
  yugi/duel/match/draw_m_i.webp \
  yugi/duel/match/draw_m_s.webp \
  yugi/duel/match/lose_m_e.webp \
  yugi/duel/match/lose_m_f.webp \
  yugi/duel/match/lose_m_g.webp \
  yugi/duel/match/lose_m_i.webp \
  yugi/duel/match/lose_m_s.webp \
  yugi/duel/match/match_DRAW_* \
  yugi/duel/match/match_LOSE_* \
  yugi/duel/match/match_WIN_* \
  yugi/duel/match/match_bord_e.webp \
  yugi/duel/match/match_bord_f.webp \
  yugi/duel/match/match_bord_g.webp \
  yugi/duel/match/match_bord_i.webp \
  yugi/duel/match/match_bord_s.webp \
  yugi/duel/match/match_draw_e.webp \
  yugi/duel/match/match_draw_f.webp \
  yugi/duel/match/match_draw_g.webp \
  yugi/duel/match/match_draw_i.webp \
  yugi/duel/match/match_draw_s.webp \
  yugi/duel/match/match_lose_e.webp \
  yugi/duel/match/match_lose_f.webp \
  yugi/duel/match/match_lose_g.webp \
  yugi/duel/match/match_lose_i.webp \
  yugi/duel/match/match_lose_s.webp \
  yugi/duel/match/match_win_e.webp \
  yugi/duel/match/match_win_f.webp \
  yugi/duel/match/match_win_g.webp \
  yugi/duel/match/match_win_i.webp \
  yugi/duel/match/match_win_s.webp \
  yugi/duel/match/pwin_m_e.webp \
  yugi/duel/match/pwin_m_f.webp \
  yugi/duel/match/pwin_m_g.webp \
  yugi/duel/match/pwin_m_i.webp \
  yugi/duel/match/pwin_m_s.webp

# pdata_df (12 files)
mk pdata_df
zero pdata_df \
  joey/deck_c/font/font_big.webp \
  joey/deck_c/font/font_big_red.webp \
  joey/deck_c/font/font_k_kousyu.webp \
  joey/deck_c/font/font_small.webp \
  kaiba/deck_c/font/font_big.webp \
  kaiba/deck_c/font/font_big_red.webp \
  kaiba/deck_c/font/font_k_kousyu.webp \
  kaiba/deck_c/font/font_small.webp \
  yugi/deck_c/font/font_big.webp \
  yugi/deck_c/font/font_big_red.webp \
  yugi/deck_c/font/font_k_kousyu.webp \
  yugi/deck_c/font/font_small.webp

# pdata_dfd (6 files)
mk pdata_dfd
zero pdata_dfd \
  joey/deck_c/export/select_1.webp \
  joey/deck_c/export/select_2.webp \
  kaiba/deck_c/export/select_1.webp \
  kaiba/deck_c/export/select_2.webp \
  yugi/deck_c/export/select_1.webp \
  yugi/deck_c/export/select_2.webp

# pdata_jk (9 files)
mk pdata_jk
zero pdata_jk \
  joey/janken/jya_eye_1.webp \
  kaiba/janken/bg_top_l.webp \
  kaiba/janken/bg_top_m.webp \
  kaiba/janken/bg_top_r.webp \
  kaiba/janken/jya_eye_1.webp \
  yugi/janken/bg_top_l.webp \
  yugi/janken/bg_top_m.webp \
  yugi/janken/bg_top_r.webp \
  yugi/janken/jya_eye_1.webp

# pdata_opt (97 files)
mk pdata_opt
zero pdata_opt \
  joey/title/op_e_cardset0.webp \
  joey/title/op_e_cardset1.webp \
  joey/title/op_e_win_16.webp \
  joey/title/op_e_win_24.webp \
  joey/title/op_e_win_32.webp \
  joey/title/op_e_win_bit.webp \
  joey/title/op_e_win_full.webp \
  joey/title/op_e_win_win.webp \
  joey/title/op_f_cardset0.webp \
  joey/title/op_f_cardset1.webp \
  joey/title/op_f_win_16.webp \
  joey/title/op_f_win_24.webp \
  joey/title/op_f_win_32.webp \
  joey/title/op_f_win_full.webp \
  joey/title/op_f_win_win.webp \
  joey/title/op_g_cardset0.webp \
  joey/title/op_g_cardset1.webp \
  joey/title/op_g_win_16.webp \
  joey/title/op_g_win_24.webp \
  joey/title/op_g_win_32.webp \
  joey/title/op_g_win_full.webp \
  joey/title/op_g_win_win.webp \
  joey/title/op_i_cardset0.webp \
  joey/title/op_i_cardset1.webp \
  joey/title/op_i_win_16.webp \
  joey/title/op_i_win_24.webp \
  joey/title/op_i_win_32.webp \
  joey/title/op_i_win_full.webp \
  joey/title/op_i_win_win.webp \
  joey/title/op_limited.webp \
  joey/title/op_s_cardset0.webp \
  joey/title/op_s_cardset1.webp \
  joey/title/op_s_win_16.webp \
  joey/title/op_s_win_24.webp \
  joey/title/op_s_win_32.webp \
  joey/title/op_s_win_full.webp \
  joey/title/op_s_win_win.webp \
  joey/title/op_sound.webp \
  joey/title/op_vol2.webp \
  kaiba/title/op_e_back.webp \
  kaiba/title/op_e_base.webp \
  kaiba/title/op_e_full.webp \
  kaiba/title/op_e_full_bit.webp \
  kaiba/title/op_e_window.webp \
  kaiba/title/op_f_back.webp \
  kaiba/title/op_f_base.webp \
  kaiba/title/op_f_full.webp \
  kaiba/title/op_f_full_bit.webp \
  kaiba/title/op_f_window.webp \
  kaiba/title/op_g_back.webp \
  kaiba/title/op_g_base.webp \
  kaiba/title/op_g_full.webp \
  kaiba/title/op_g_full_bit.webp \
  kaiba/title/op_g_window.webp \
  kaiba/title/op_i_back.webp \
  kaiba/title/op_i_base.webp \
  kaiba/title/op_i_full.webp \
  kaiba/title/op_i_full_bit.webp \
  kaiba/title/op_i_window.webp \
  kaiba/title/op_s_back.webp \
  kaiba/title/op_s_base.webp \
  kaiba/title/op_s_full.webp \
  kaiba/title/op_s_full_bit.webp \
  kaiba/title/op_s_window.webp \
  kaiba/title/op_sound.webp \
  kaiba/title/op_waku_bit.webp \
  kaiba/title/op_waku_full.webp \
  kaiba/title/op_waku_wind.webp \
  yugi/title/op_e_back.webp \
  yugi/title/op_e_base.webp \
  yugi/title/op_e_full.webp \
  yugi/title/op_e_full_bit.webp \
  yugi/title/op_e_window.webp \
  yugi/title/op_f_back.webp \
  yugi/title/op_f_base.webp \
  yugi/title/op_f_full.webp \
  yugi/title/op_f_full_bit.webp \
  yugi/title/op_f_window.webp \
  yugi/title/op_g_back.webp \
  yugi/title/op_g_base.webp \
  yugi/title/op_g_full.webp \
  yugi/title/op_g_full_bit.webp \
  yugi/title/op_g_window.webp \
  yugi/title/op_i_back.webp \
  yugi/title/op_i_base.webp \
  yugi/title/op_i_full.webp \
  yugi/title/op_i_full_bit.webp \
  yugi/title/op_i_window.webp \
  yugi/title/op_s_back.webp \
  yugi/title/op_s_base.webp \
  yugi/title/op_s_full.webp \
  yugi/title/op_s_full_bit.webp \
  yugi/title/op_s_window.webp \
  yugi/title/op_sound.webp \
  yugi/title/op_waku_bit.webp \
  yugi/title/op_waku_full.webp \
  yugi/title/op_waku_wind.webp

# pdata_ts_base_j (1 files)
mk pdata_ts_base_j
zero pdata_ts_base_j \
  joey/title/menu_e_d_ani0.webp

# pdata_ts_glow2 (7 files)
mk pdata_ts_glow2
zero pdata_ts_glow2 \
  yugi/title/menu_e_d_ani0.webp \
  yugi/title/menu_e_d_ani1.webp \
  yugi/title/menu_e_d_ani2.webp \
  yugi/title/menu_e_d_ani3.webp \
  yugi/title/menu_e_d_ani4.webp \
  yugi/title/menu_e_d_ani5.webp \
  yugi/title/menu_e_d_ani6.webp

# pdata_ts_panel_k (1 files)
mk pdata_ts_panel_k
zero pdata_ts_panel_k \
  kaiba/title/menu_e_duel.webp

# pdata_jk2 (14 files)
mk pdata_jk2
zero pdata_jk2 \
  joey/janken/belt1.webp \
  joey/janken/belt2.webp \
  joey/janken/belt3.webp \
  joey/janken/belt4.webp \
  joey/janken/belt5.webp \
  joey/janken/belt6.webp \
  kaiba/janken/jya_select1.webp \
  kaiba/janken/jya_select2e.webp \
  kaiba/janken/start_f_cir_e0.webp \
  kaiba/janken/start_f_cir_e1.webp \
  kaiba/janken/start_f_cir_e2.webp \
  kaiba/janken/start_s_cir_e0.webp \
  kaiba/janken/start_s_cir_e1.webp \
  kaiba/janken/start_s_cir_e2.webp

# pdata_cl (36 files)
mk pdata_cl
zero pdata_cl \
  yugi/list/back_off_e.webp \
  yugi/list/back_off_f.webp \
  yugi/list/back_off_g.webp \
  yugi/list/back_off_i.webp \
  yugi/list/back_off_s.webp \
  yugi/list/back_on_e.webp \
  yugi/list/back_on_f.webp \
  yugi/list/back_on_g.webp \
  yugi/list/back_on_i.webp \
  yugi/list/back_on_s.webp \
  yugi/list/card_waku_s.webp \
  yugi/list/get_font.webp \
  yugi/list/get_symbol.webp \
  yugi/list/list_bg.webp \
  yugi/list/list_name_e.webp \
  yugi/list/list_name_f.webp \
  yugi/list/list_name_g.webp \
  yugi/list/list_name_i.webp \
  yugi/list/list_name_s.webp \
  yugi/list/new_anime_e.webp \
  yugi/list/new_anime_f.webp \
  yugi/list/new_anime_g.webp \
  yugi/list/new_anime_i.webp \
  yugi/list/new_anime_s.webp \
  yugi/list/null.webp \
  yugi/list/page_font.webp \
  yugi/list/pap_line.webp \
  yugi/list/pe_yaji_l1.webp \
  yugi/list/pe_yaji_l2.webp \
  yugi/list/pe_yaji_r1.webp \
  yugi/list/pe_yaji_r2.webp \
  yugi/list/scroll_box.webp \
  yugi/list/scroll_minus0.webp \
  yugi/list/scroll_minus1.webp \
  yugi/list/scroll_plus0.webp \
  yugi/list/scroll_plus1.webp

# pdata_de (4 files)
mk pdata_de
zero pdata_de \
  yugi/deck_c/kabegami/kaban_bar.webp \
  yugi/deck_c/kabegami/kaban_down.webp \
  yugi/deck_c/kabegami/kaban_kage.webp \
  yugi/deck_c/kabegami/kaban_up.webp

echo "packs built under $OUT:"; ls -d "$OUT"/pdata_*
