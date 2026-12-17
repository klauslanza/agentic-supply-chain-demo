from catalog import api
from scenarios import scenario


@scenario("Active offer is orderable")
def test_active_offer_is_orderable():
    assert api.is_orderable("fiber-1g")


@scenario("Retired offer is not orderable")
def test_retired_offer_is_not_orderable():
    assert not api.is_orderable("copper-20m")


@scenario("Unknown offer is not orderable")
def test_unknown_offer_is_not_orderable():
    assert not api.is_orderable("does-not-exist")
