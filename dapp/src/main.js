import "./style.css";

document.querySelector("#app").innerHTML = `
  <main>
    <h1>Cardano Secure Vault</h1>
    <p>Gestión de depósitos y retiros en Cardano.</p>
    <button id="connect">Conectar Typhon</button>
    <section id="status">
      <p>Estado: cartera desconectada</p>
    </section>
  </main>
`;

const connectButton = document.querySelector("#connect");
const status = document.querySelector("#status");

connectButton.addEventListener("click", async () => {
  try {
    status.textContent = "Conectando con Typhon...";

    const wallet = window.cardano?.typhoncip30?.typhon;

    if (!wallet) {
      throw new Error("No se encontró Typhon.");
    }

    const permission = await wallet.enable();

    if (!permission.status) {
      throw new Error("No se autorizó la conexión con Typhon.");
    }

    const network = await wallet.getNetworkId();
    const address = await wallet.getAddress();
    const balance = await wallet.getBalance();

    if (!network.status || !address.status || !balance.status) {
      throw new Error("Typhon no pudo devolver los datos de la cartera.");
    }

    status.innerHTML = `
      <p>Estado: cartera conectada</p>
      <p>Red: ${network.data === 1 ? "Mainnet" : "Testnet"}</p>
      <p>Dirección: ${address.data}</p>
      <p>Saldo en lovelace: ${balance.data.ada}</p>
    `;

  } catch (error) {
    status.textContent = "Error: " + error.message;
  }
});