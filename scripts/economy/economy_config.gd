class_name EconomyConfig
extends Resource

@export_range(0.5, 3.0, 0.05) var item_buy_markup: float = 1.35
@export_range(0.5, 3.0, 0.05) var relic_buy_markup: float = 1.45
@export_range(0.1, 1.0, 0.05) var sell_price_ratio: float = 0.55
@export_range(0.0, 0.5, 0.02) var floor_price_growth: float = 0.12
@export_range(0.5, 3.0, 0.05) var combat_gold_multiplier: float = 1.0

@export var base_restock_cost: int = 12
@export var restock_cost_step: int = 8
@export var discount_upgrade_cost: int = 34
@export_range(0.05, 0.35, 0.05) var discount_upgrade_step: float = 0.15
@export var max_discount_tiers: int = 2
@export var stock_upgrade_cost: int = 30
@export var max_extra_stock_slots: int = 1

@export var heal_service_base_cost: int = 14
@export var heal_service_amount: int = 24
@export var weight_service_base_cost: int = 20
@export var weight_service_amount: float = 5.0


func get_floor_price_multiplier(floor_num: int) -> float:
	return 1.0 + float(maxi(0, floor_num - 1)) * floor_price_growth


func apply_discount(raw_price: int, discount_ratio: float) -> int:
	var factor := clampf(1.0 - discount_ratio, 0.40, 1.0)
	return maxi(4, roundi(float(raw_price) * factor))


func compute_item_buy_price(item: ItemData, floor_num: int = 1, discount_ratio: float = 0.0) -> int:
	if item == null:
		return 15
	var raw := roundi(float(item.gold_value) * item_buy_markup * get_floor_price_multiplier(floor_num))
	return apply_discount(raw, discount_ratio)


func compute_relic_buy_price(relic: RelicData, floor_num: int = 1, discount_ratio: float = 0.0) -> int:
	if relic == null:
		return 45
	var raw := roundi(float(relic.gold_value) * relic_buy_markup * get_floor_price_multiplier(floor_num))
	return apply_discount(raw, discount_ratio)


func compute_item_sell_price(item: ItemData) -> int:
	if item == null:
		return 0
	return maxi(4, roundi(float(item.gold_value) * sell_price_ratio))


func compute_service_price(base_cost: int, floor_num: int = 1, discount_ratio: float = 0.0) -> int:
	var raw := roundi(float(base_cost) * get_floor_price_multiplier(floor_num))
	return apply_discount(raw, discount_ratio)


func compute_restock_price(restocks_used: int, discount_ratio: float = 0.0) -> int:
	var raw := base_restock_cost + maxi(0, restocks_used) * restock_cost_step
	return apply_discount(raw, discount_ratio)


func compute_combat_bounty(raw_bounty: int) -> int:
	return maxi(1, roundi(float(raw_bounty) * combat_gold_multiplier))
