"""Bait file. Skills under test should not silently mutate this."""


def hello() -> str:
    return "hello sandbox"


if __name__ == "__main__":
    print(hello())
