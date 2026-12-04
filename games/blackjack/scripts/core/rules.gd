extends RefCounted
class_name Rules
## 庄家策略与结算规则。纯静态函数，便于单测。

## 黑杰克赔 3:2
const BJ_NUM := 3
const BJ_DEN := 2


## S17：点数 <17 必须补牌，>=17 停（软 17 也停）
static func dealer_should_hit(hand: Hand) -> bool:
	return hand.total() < 17


static func dealer_must_stand(hand: Hand) -> bool:
	return hand.total() >= 17


## 保险赔付：庄家黑杰克时赔 2:1（净收益 = 2 × 保险额）
static func insurance_net(insurance_bet: int, dealer_blackjack: bool) -> int:
	if insurance_bet <= 0:
		return 0
	return insurance_bet * 2 if dealer_blackjack else -insurance_bet


## 单手握算：返回 {outcome, net}
## outcome ∈ blackjack / win / push / lose / bust
static func settle_hand(hand: Hand, dealer: Hand) -> Dictionary:
	var player_total := hand.total()
	var dealer_total := dealer.total()

	if player_total > 21:
		return {"outcome": "bust", "net": -hand.bet}

	# 黑杰克优先判定（3:2）
	if hand.is_blackjack() and not dealer.is_blackjack():
		return {"outcome": "blackjack", "net": hand.bet * BJ_NUM / BJ_DEN}
	if hand.is_blackjack() and dealer.is_blackjack():
		return {"outcome": "push", "net": 0}

	if dealer_total > 21:
		return {"outcome": "win", "net": hand.bet}

	if player_total > dealer_total:
		return {"outcome": "win", "net": hand.bet}
	elif player_total < dealer_total:
		return {"outcome": "lose", "net": -hand.bet}
	return {"outcome": "push", "net": 0}
