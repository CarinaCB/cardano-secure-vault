
import "./style.css";
import blueprint from "../../plutus.json";

const validator = blueprint.validators.find(
  (item) => item.title === "vault.vault.spend"
);

console.log("Validador encontrado:", validator?.title);
console.log("Hash del contrato:", validator?.hash);
console.log("Código compilado disponible:", Boolean(validator?.compiledCode));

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
    connectButton.disabled = true;
    status.textContent = "Conectando con Typhon...";

    const wallet = window.cardano?.typhoncip30?.typhon;
    const connector = window.cardano?.typhoncip30;

    if (!wallet || typeof connector?.enable !== "function") {
      throw new Error("No se encontró Typhon.");
    }

    const permission = await wallet.enable();

    if (!permission.status) {
      throw new Error("No se autorizó la conexión con Typhon.");
    }

    const cip30Api = await connector.enable();

    if (!cip30Api || typeof cip30Api.getUtxos !== "function") {
      throw new Error("No se pudo obtener la API CIP-30 de Typhon.");
    }

    const network = await wallet.getNetworkId();
    const address = await wallet.getAddress();

    if (!network.status || !address.status) {
      throw new Error("Typhon no pudo devolver los datos de la cartera.");
    }

    if (network.data !== 0) {
      throw new Error("La cartera no está en una red de pruebas.");
    }

    status.textContent = "Inicializando Lucid...";

    const { Lucid, Koios, getAddressDetails } = await import("@lucid-evolution/lucid");

    const lucid = await Lucid(
      new Koios("/koios"),
      "Preprod"
    );

    lucid.selectWallet.fromAPI(cip30Api);

    status.textContent = "Consultando UTXO de la cartera...";

    const lucidAddress = await lucid.wallet().address();
    const paymentCredential = getAddressDetails(lucidAddress)?.paymentCredential;
    const ownerHash = paymentCredential?.type === "Key" ? paymentCredential.hash : null;
  

    console.log("VerificationKeyHash del propietario:", ownerHash);
    const utxos = await lucid.wallet().getUtxos();

    const totalLovelace = utxos.reduce(
      (total, utxo) => total + (utxo.assets.lovelace ?? 0n),
      0n
    );

    const totalAda = Number(totalLovelace) / 1_000_000;

    status.innerHTML = `
      <p>Estado: Typhon y Lucid conectados</p>
      <p>Red: PreProd</p>
      <p>Dirección: ${address.data}</p>
      <p>Dirección reconocida por Lucid: ${lucidAddress}</p>
      <p>UTXO encontrados: ${utxos.length}</p>
      <p>Saldo consultado por Lucid: ${totalAda.toLocaleString("es-ES")} ADA</p>
      <p>VerificationKeyHash del propietario: ${ownerHash ?? "No disponible"}</p>
    `;

    console.log("Lucid conectado correctamente.");
    console.log("UTXO:", utxos);

  } catch (error) {
    status.textContent = "Error: " + error.message;
    console.error("Error de integración:", error);
  } finally {
    connectButton.disabled = false;
  }
});

