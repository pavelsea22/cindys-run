extends GutTest
## The tombstone's pop-up / stand / sink-away curve.


func test_starts_and_ends_flat() -> void:
	assert_eq(Tombstone.height_scale(0.0), 0.0)
	assert_eq(Tombstone.height_scale(Tombstone.LIFETIME), 0.0)
	assert_eq(Tombstone.height_scale(Tombstone.LIFETIME + 1.0), 0.0)


func test_pops_up_with_an_overshoot_then_stands() -> void:
	var peak := 0.0
	var t := 0.0
	while t < Tombstone.RISE_TIME:
		peak = maxf(peak, Tombstone.height_scale(t))
		t += 1.0 / 60.0
	assert_gt(peak, 1.05, "overshoots a little")
	assert_lt(peak, 1.3)
	assert_almost_eq(Tombstone.height_scale(Tombstone.RISE_TIME), 1.0, 0.01)
	assert_eq(Tombstone.height_scale(Tombstone.LIFETIME / 2.0), 1.0)


func test_sinks_steadily_at_the_end() -> void:
	var prev := 1.0
	var t := Tombstone.LIFETIME - Tombstone.SINK_TIME
	while t < Tombstone.LIFETIME:
		var h := Tombstone.height_scale(t)
		assert_true(h <= prev + 1e-6, "never grows back while sinking (t=%.2f)" % t)
		prev = h
		t += 1.0 / 60.0
	assert_lt(prev, 0.1)
