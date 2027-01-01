extends RefCounted
## Small comparison cells use familiar units. Keep the unabridged estimate
## on inspection and the original Training strings in the evidence record.
const Locale := preload("res://src/localization/game_locale.gd")


static func grouped(text: String) -> String:
	var at := text.find(".")
	if at < 0:
		at = text.length()
	for index in range(at - 3, 0, -3):
		text = text.insert(index,",")
	return text


## Use four significant digits, carrying 999.95M into 1B and 9999.5 ten
## thousands into one hundred million. Future magnitudes keep an exponent.
static func compact(amount: float) -> String:
	if amount < 999.995:
		return String.num(amount,2).trim_suffix(".0")
	var chinese := Locale.current() == "zh_CN"
	if amount < (9999.5 if chinese else 99999.5):
		return grouped(str(roundi(amount)))
	if amount >= (1e16 if chinese else 1e15):
		return scientific(log(amount) / log(10.0))
	var step := 4 if chinese else 3
	var power := step
	while power <= 12:
		var units := amount / pow(10.0,power)
		var decimals := 3 if units < 10 else 2 if units < 100 else 1 if units < 1000 else 0
		var text := String.num(units,decimals).trim_suffix(".0")
		if float(text) < pow(10.0,step):
			if chinese:
				return Locale.text({4:"%s × 10,000",8:"%s × 100,000,000",12:"%s × 1,000,000,000,000"}[power]) % text
			return text + {3:"K",6:"M",9:"B",12:"T"}[power]
		power += step
	return scientific(log(amount) / log(10.0))


static func scientific(logarithm: float, decimals := 2) -> String:
	var exponent := floori(logarithm)
	var leading := String.num(pow(10.0,logarithm-exponent),decimals).trim_suffix(".0")
	if float(leading) >= 10.0:
		leading = "1"
		exponent += 1
	return leading + "e" + str(exponent)


static func estimate(count: BigValue, precise := false) -> String:
	if count.layer == 0 and count.magnitude < 1e15 and precise:
		return grouped(String.num(count.magnitude,4).trim_suffix(".0"))
	if count.layer == 0 and not precise:
		return compact(count.magnitude)
	if count.layer <= 1 and count.log10_float() < 1e6:
		return scientific(count.log10_float(),7 if precise else 2)
	return count.to_short_string(7 if precise else 3)


## Do not reinterpret a missing or non-numeric saved sample.
static func sample(stored: String) -> String:
	if stored.is_valid_float():
		var amount := float(stored)
		if is_finite(amount) and amount >= 1000.0:
			return compact(amount)
	return stored
