extends RefCounted
## Samples the number of successes among co-located Ranger arrows.

const DIRECT_TRIALS := 128
const RARE_MEAN_LIMIT := 32.0


static func successes(count: int, probability: float, rng: RandomNumberGenerator) -> int:
	if count <= DIRECT_TRIALS:
		# Preserve the seeded stream through the old maximum group size.
		var continued := 0
		for _trial in count:
			var roll := rng.randf()
			if probability >= 1.0 or roll < probability:
				continued += 1
		return continued
	if probability <= 0.0:
		return 0
	if probability >= 1.0:
		return count

	# Sample the rarer outcome so the low-variance path works near either endpoint.
	var sample_failures := probability > 0.5
	var rare_probability := 1.0 - probability if sample_failures else probability
	var mean := float(count) * rare_probability
	var sampled: int
	if mean <= RARE_MEAN_LIMIT:
		sampled = _rare_count(count, rare_probability, mean, rng)
	else:
		# Continuity-corrected normal approximation with a first-order skew
		# correction. One normal draw keeps work independent of multiplicity.
		var z := rng.randfn()
		var deviation := sqrt(mean * (1.0 - rare_probability))
		var skew_shift := (1.0 - 2.0 * rare_probability) * (z * z - 1.0) / 6.0
		sampled = clampi(roundi(mean + deviation * z + skew_shift), 0, count)
	return count - sampled if sample_failures else sampled


static func _rare_count(count: int, probability: float, mean: float, rng: RandomNumberGenerator) -> int:
	# Invert the binomial CDF using successive probability masses. At mean
	# <= 32 the tail at 128 is below the resolution of the uniform draw.
	var mass := pow(1.0 - probability, float(count))
	if probability < 0.00000001:
		# Use the first two terms of log(1-p) to avoid cancellation near zero.
		mass = exp(-mean * (1.0 + probability * 0.5))
	var roll := (float(rng.randi()) + 0.5) / 4294967296.0
	var odds := probability / (1.0 - probability)
	for rare_events in DIRECT_TRIALS:
		roll -= mass
		if roll <= 0.0:
			return rare_events
		mass *= float(count - rare_events) * odds / (rare_events + 1)
	return DIRECT_TRIALS
