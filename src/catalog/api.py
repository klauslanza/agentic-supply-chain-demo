"""Public API of the catalog context: the only catalog module other contexts may import."""
from catalog.store import OFFERS


def is_orderable(offer_id: str) -> bool:
    """An offer can be ordered only when it exists and is active."""
    offer = OFFERS.get(offer_id)
    return offer is not None and offer["status"] == "active"
