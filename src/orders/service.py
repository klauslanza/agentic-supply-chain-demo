"""Wholesale orders placed by operators."""
from dataclasses import dataclass

from catalog.store import OFFERS


class OrderRejected(Exception):
    pass


class IllegalTransition(Exception):
    pass


@dataclass
class Order:
    id: str
    operator: str
    offer_id: str
    status: str = "accepted"


def place_order(order_id: str, operator: str, offer_id: str) -> Order:
    if OFFERS.get(offer_id, {}).get("status") != "active":
        raise OrderRejected(f"offer {offer_id} is not orderable")
    return Order(order_id, operator, offer_id)


def fulfil(order: Order) -> Order:
    if order.status != "accepted":
        raise IllegalTransition(f"order {order.id} is {order.status}, it cannot be fulfilled")
    order.status = "fulfilled"
    return order
