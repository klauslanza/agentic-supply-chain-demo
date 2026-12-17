import pytest

from orders.service import IllegalTransition, OrderRejected, fulfil, place_order
from scenarios import scenario


@scenario("Order for an active offer is accepted")
def test_order_for_active_offer_is_accepted():
    assert place_order("o-1", "operator-a", "fiber-1g").status == "accepted"


@scenario("Order for a retired offer is rejected")
def test_order_for_retired_offer_is_rejected():
    with pytest.raises(OrderRejected):
        place_order("o-2", "operator-a", "copper-20m")


@scenario("Accepted order is fulfilled")
def test_accepted_order_is_fulfilled():
    assert fulfil(place_order("o-3", "operator-a", "fiber-10g")).status == "fulfilled"


@scenario("Fulfilled order cannot be fulfilled again")
def test_fulfilled_order_cannot_be_fulfilled_again():
    order = fulfil(place_order("o-4", "operator-a", "fiber-10g"))
    with pytest.raises(IllegalTransition):
        fulfil(order)


@scenario("Accepted order can be cancelled")
def test_accepted_order_can_be_cancelled():
    from orders.service import cancel
    assert cancel(place_order("o-5", "operator-a", "fiber-1g")).status == "cancelled"


@scenario("Fulfilled order cannot be cancelled")
def test_fulfilled_order_cannot_be_cancelled():
    from orders.service import cancel
    with pytest.raises(IllegalTransition):
        cancel(fulfil(place_order("o-6", "operator-a", "fiber-1g")))
