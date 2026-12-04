import json
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parent.parent
CONTRACT_PATH = PROJECT_ROOT / "plutus.json"


def load_validator():
    with CONTRACT_PATH.open("r", encoding="utf-8") as file:
        blueprint = json.load(file)

    for validator in blueprint["validators"]:
        if validator["title"] == "vault.vault.spend":
            return validator

    raise ValueError("No se encontró el validador principal del Vault")

from pycardano import Address, Network, ScriptHash


def generate_vault_address():
    validator = load_validator()

    script_hash = ScriptHash(
        bytes.fromhex(validator["hash"])
    )

    address = Address(
        payment_part=script_hash,
        network=Network.TESTNET
    )

    return address