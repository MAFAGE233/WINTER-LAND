extends RefCounted

func run(client: Node) -> bool:
	if client.gear().get("body")!="woman" or client.gear().has("top"): return false
	await client.bonus()
	if client.balance()!=1000000: return false
	await client.api.wardrobe("",false,"",true)
	if client.balance()!=1000000: return false
	var expected := 1000000
	for id in ["varsity","denim","sneak","beanie","scarf","nova"]:
		await client.wear(id)
		expected -= int(client.Closet.ITEMS[id][1])
		if client.balance()!=expected: return false
	await client.wear("scarf",true)
	if client.gear().has("extra"): return false
	await client.wear("scarf")
	if client.balance()!=expected: return false
	print("PASS bonus once, purchase, unequip, free re-equip")
	return true
