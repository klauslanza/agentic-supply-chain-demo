"""Internal storage of the catalog context. Other contexts must not import it: they go through catalog.api."""

OFFERS = {
    "fiber-1g": {"name": "Fiber 1 Gbit/s", "status": "active"},
    "fiber-10g": {"name": "Fiber 10 Gbit/s", "status": "active"},
    "copper-20m": {"name": "Copper 20 Mbit/s", "status": "retired"},
}
