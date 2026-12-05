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
    console.log("Iniciando conexión CIP-30");

const cip30Api = await window.cardano.typhoncip30.enable();

console.log("Conexión CIP-30 terminada:", cip30Api);
    

console.log("API CIP-30:", cip30Api);
console.log("API completa:", cip30Api);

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

console.log("Métodos disponibles en Typhon:");
console.log(Object.keys(window.cardano.typhoncip30.typhon));
console.log("Conector CIP-30:", Object.keys(window.cardano.typhoncip30));
console.log("Método enable CIP-30:", typeof window.cardano.typhoncip30.enable);
import("@lucid-evolution/lucid").then(m => console.log("Lucid:", typeof m.Lucid, typeof m.Koios)).catch(console.error);