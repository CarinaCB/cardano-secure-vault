from importlib.metadata import version
import requests

from config import NETWORK, PROJECT_NAME, KOIOS_URL
from contract import generate_vault_address, get_vault_balance


def get_blockchain_status():
    response = requests.get(
        f"{KOIOS_URL}/tip",
        timeout=20
    )
    response.raise_for_status()
    return response.json()[0]


def main():
    print("================================")
    print(f"       {PROJECT_NAME}")
    print("================================")

    print(f"PyCardano: {version('pycardano')}")
    print(f"Red: Cardano {NETWORK.capitalize()} Testnet")

    try:
        block = get_blockchain_status()

        print("\n--- BLOCKCHAIN ---")
        print("Conexión: Correcta")
        print(f"Era: {block['era']}")
        print(f"Epoch: {block['epoch_no']}")
        print(f"Último bloque: {block['block_height']}")

        print("\n--- VAULT ---")
        address = generate_vault_address()
        balance = get_vault_balance()

        print(f"Dirección: {address}")
        print(f"UTXO: {balance['utxo_count']}")
        print(f"Lovelace: {balance['lovelace']}")
        print(f"Saldo: {balance['ada']} ADA")

    except (requests.RequestException, ValueError, KeyError) as error:
        print("\nError al consultar Cardano:")
        print(error)


if __name__ == "__main__":
    main()