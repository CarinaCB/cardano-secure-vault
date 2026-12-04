import requests
from importlib.metadata import version

from config import NETWORK, PROJECT_NAME, KOIOS_URL
from contract import generate_vault_address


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
        print(f"Dirección: {address}")

    except requests.RequestException as error:
        print("\nError al conectar con Cardano:")
        print(error)


if __name__ == "__main__":
    main()