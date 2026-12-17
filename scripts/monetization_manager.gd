extends Node

signal rewarded_ad_completed
signal ads_removed_purchased

const TEST_REWARDED_AD_ID: String = "ca-app-pub-3940256099942544/5224354917"
const REMOVE_ADS_SKU: String = "remove_ads"

var _billing: Object = null


func _ready() -> void:
	if Engine.has_singleton("GodotGooglePlayBilling"):
		_billing = Engine.get_singleton("GodotGooglePlayBilling")
		if _billing.has_method("startConnection"):
			_billing.startConnection()


func show_rewarded_ad() -> void:
	if SaveManager.ads_removed:
		rewarded_ad_completed.emit()
		return

	if OS.get_name() == "Android" and Engine.has_singleton("PoingAdMob"):
		# Native AdMob plugin hookup (install PoingAdMob in addons/ for production)
		var admob := Engine.get_singleton("PoingAdMob")
		if admob.has_method("load_rewarded_ad"):
			admob.load_rewarded_ad(TEST_REWARDED_AD_ID)
			rewarded_ad_completed.emit()
			return

	# Editor / Mac desktop test simulation
	await get_tree().create_timer(0.35).timeout
	rewarded_ad_completed.emit()


func purchase_remove_ads() -> void:
	if SaveManager.ads_removed:
		return

	if OS.get_name() == "Android" and _billing != null and _billing.has_method("purchase"):
		_billing.purchase(REMOVE_ADS_SKU)
		return

	# Editor / Mac desktop test simulation
	SaveManager.set_ads_removed(true)
	ads_removed_purchased.emit()
