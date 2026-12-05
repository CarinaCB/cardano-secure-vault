
import json
from pathlib import Path
import requests
from decimal import Decimal
from config import KOIOS_URL


PROJECT_ROOT = Path(__file__).resolve().parent.parent
CONTRACT_PATH = PROJECT_ROOT / "plutus.json"

BECH32_CHARSET = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"


def load_validator():
    with CONTRACT_PATH.open("r", encoding="utf-8") as file:
        blueprint = json.load(file)

    for validator in blueprint["validators"]:
        if validator["title"] == "vault.vault.spend":
            return validator

    raise ValueError("No se encontró el validador principal del Vault")


def bech32_polymod(values):
    generators = [
        0x3b6a57b2,
        0x26508e6d,
        0x1ea119fa,
        0x3d4233dd,
        0x2a1462b3
    ]

    checksum = 1

    for value in values:
        top = checksum >> 25
        checksum = ((checksum & 0x1ffffff) << 5) ^ value

        for index in range(5):
            if (top >> index) & 1:
                checksum ^= generators[index]

    return checksum


def bech32_hrp_expand(hrp):
    return (
        [ord(char) >> 5 for char in hrp]
        + [0]
        + [ord(char) & 31 for char in hrp]
    )


def convert_bits(data, from_bits, to_bits):
    accumulator = 0
    bits = 0
    result = []
    max_value = (1 << to_bits) - 1

    for value in data:
        if value < 0 or value >> from_bits:
            raise ValueError("Valor inválido para convertir a Bech32")

        accumulator = (accumulator << from_bits) | value
        bits += from_bits

        while bits >= to_bits:
            bits -= to_bits
            result.append((accumulator >> bits) & max_value)

    if bits:
        result.append((accumulator << (to_bits - bits)) & max_value)

    return result


def bech32_encode(hrp, data):
    values = bech32_hrp_expand(hrp) + data
    polymod = bech32_polymod(values + [0] * 6) ^ 1

    checksum = [
        (polymod >> (5 * (5 - index))) & 31
        for index in range(6)
    ]

    return hrp + "1" + "".join(
        BECH32_CHARSET[value] for value in data + checksum
    )


def generate_vault_address():
    validator = load_validator()
    script_hash = bytes.fromhex(validator["hash"])

    if len(script_hash) != 28:
        raise ValueError("El hash del validador debe tener 28 bytes")

    # Dirección enterprise de script en la red de pruebas Cardano.
    address_bytes = bytes([0x70]) + script_hash
    address_data = convert_bits(address_bytes, 8, 5)

    return bech32_encode("addr_test", address_data)


def get_vault_balance():
    address = str(generate_vault_address())

    response = requests.post(
        f"{KOIOS_URL}/address_utxos",
        json={"_addresses": [address]},
        timeout=30
    )
    response.raise_for_status()

    utxos = response.json()

    total_lovelace = sum(
        int(utxo["value"]) for utxo in utxos
    )

    total_ada = Decimal(total_lovelace) / Decimal(1_000_000)

    return {
        "address": address,
        "utxo_count": len(utxos),
        "lovelace": total_lovelace,
        "ada": total_ada
    }
