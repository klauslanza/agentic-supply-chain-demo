"""Links a test to the OpenSpec scenario it verifies: checks/traceability.py looks for these names."""


def scenario(name):
    def mark(test):
        test.scenario = name
        return test
    return mark
