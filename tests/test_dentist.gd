extends SceneTree
## Are the Russian Dentist's shown odds true, and what does each way of playing earn?
## godot --headless --path . -s tests/test_dentist.gd

func _initialize() -> void:
	var failed := 0
	var checks := 0
	var said := {}                                                      # shown risk (rounded) -> [times pulled, times bitten]
	for way: String in ["careful", "clever", "greedy", "random"]:
		var net := 0.0
		var bitten := 0
		var n := 50000
		for g in n:
			var d := RussianDentist.new(1, 18)
			if way == "clever":
				for i in 3:
					d.tap(i)
			var goal: int = {"careful": 1, "clever": 4, "greedy": 7, "random": randi_range(1, 9)}[way]
			while d.over == "" and d.pulled.size() < goal:
				var best := -1
				for i in 10:
					if not d.pulled.has(i) and (best < 0 or d.risk(i) < d.risk(best)):
						best = i
				var key := roundi(d.risk(best) * 50.0)
				var was: Array = said.get(key, [0, 0, 0.0])
				was[0] += 1
				was[2] += d.risk(best)
				d.pull(best)
				if d.over == "bitten":
					was[1] += 1
				said[key] = was
			d.stop()
			if d.over == "bitten":
				net -= 18
				bitten += 1
			else:
				net += d.prize()
		print("%s: bitten %.0f%%, average result %+.2f of a stake worth 18" % [way, 100.0 * bitten / n, net / n])
	for key: int in said:
		var s: Array = said[key]
		if s[0] > 2000:
			checks += 1
			if absf(float(s[1]) / s[0] - float(s[2]) / s[0]) > 0.02:
				failed += 1
				print("FAIL shown %.3f, happened %.3f" % [s[2] / s[0], float(s[1]) / s[0]])
	var d := RussianDentist.new(1, 18)
	for i in 5:
		d.tap(0)
	checks += 3
	failed += int(d.taps != 0) + int(d.tap(1)) + int(d.stop())             # no fourth tap, and no prize for nothing
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
