extends GutTest
## Tuning matches the design's seconds-based values and keeps its internal invariants.


func test_seconds_based_values_match_the_design() -> void:
	assert_eq(Tuning.INK_REGEN_FRAMES * 2, Tuning.SIM_HZ * 5, "Ink regen is 2.5 s")
	assert_eq(Tuning.SPLASH_REVEAL_FRAMES * 10, Tuning.SIM_HZ * 6, "Splash Reveal is 0.6 s")
	assert_eq(Tuning.DECOY_FRAMES * 10, Tuning.SIM_HZ * 8, "Brush Decoy is 0.8 s")
	assert_eq(Tuning.FOOTPRINT_FADE_FRAMES, Tuning.SIM_HZ, "footprints fade after 1 s")
	assert_eq(Tuning.BARRIER_INK_DRAIN_FRAMES, Tuning.SIM_HZ, "Barrier drains 1 Ink per second")
	assert_eq(Tuning.BURN_START_FRAMES, Tuning.SIM_HZ * 20, "scroll starts burning at 20 s")
	assert_eq(Tuning.BURN_FULL_FRAMES, Tuning.SIM_HZ * 40, "burn reaches its limit at 40 s")
	assert_eq(Tuning.DISCONNECT_GRACE_FRAMES, Tuning.SIM_HZ * 10, "10 s reconnection window")
	assert_eq(Tuning.CHECKSUM_INTERVAL_FRAMES, Tuning.SIM_HZ, "checksum every second")


func test_dash_invariants() -> void:
	assert_lt(Tuning.DASH_INVULN_FRAMES, Tuning.DASH_FRAMES)
	assert_lt(Tuning.DASH_CANCEL_FROM_FRAME, Tuning.DASH_FRAMES)


func test_rollback_window_covers_input_delay() -> void:
	assert_gt(Tuning.MAX_ROLLBACK_FRAMES, Tuning.INPUT_DELAY_FRAMES)


func test_ink_costs_fit_the_pool() -> void:
	assert_lte(Tuning.NEEDLE_INK_COST, Tuning.INK_MAX)
	assert_lte(Tuning.DASH_INK_COST, Tuning.INK_MAX)
	assert_lte(Tuning.REFLECT_INK_REFUND, Tuning.INK_MAX)


func test_burn_ends_inside_the_arena() -> void:
	assert_gt(Tuning.BURN_FULL_FRAMES, Tuning.BURN_START_FRAMES)
	assert_gt(Tuning.BURN_FINAL_AREA_PERCENT, 0)
	assert_lt(Tuning.BURN_FINAL_AREA_PERCENT, 100)


func test_movement_matches_the_prototype() -> void:
	assert_eq(Tuning.RUN_SPEED_SUBPX, Tuning.SUBPX_PER_PX * 3, "run is 3 px per frame")
	# creep is 1.3 px per frame: 332.8 sub-px, rounded
	assert_eq(Tuning.CREEP_SPEED_SUBPX, (Tuning.SUBPX_PER_PX * 13 + 5) / 10)
	var radius: int = Tuning.PLAYER_RADIUS_PX * Tuning.SUBPX_PER_PX
	assert_lt(Tuning.RUN_SPEED_SUBPX, radius, "a step is shorter than the radius")


func test_ink_sub_units_divide_evenly() -> void:
	assert_eq(Tuning.INK_SUBUNITS % Tuning.INK_REGEN_FRAMES, 0, "regen per frame is whole")
	assert_eq(Tuning.INK_SUBUNITS % Tuning.BARRIER_INK_DRAIN_FRAMES, 0, "drain per frame is whole")
