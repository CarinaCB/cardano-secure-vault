# Cardano Secure Vault

A smart contract vault built with **Aiken** for the Cardano blockchain.

## Overview

Cardano Secure Vault is an educational blockchain project designed to explore smart contract development and on-chain security validation.

The validator enforces ownership authorization, partial withdrawals, and preservation of the remaining vault balance and native assets.

## Features

- Owner authorization through transaction signatures.
- Partial ADA withdrawals.
- Validation of available funds.
- Verification of the remaining vault balance.
- Preservation of native tokens.
- Validation of vault continuation and owner payout outputs.
- Automated tests using Aiken.

## Technology Stack

- **Blockchain:** Cardano
- **Smart Contract Language:** Aiken
- **Testing:** Aiken test framework
- **Version Control:** Git and GitHub
- **CI:** GitHub Actions

## Project Structure

```text
cardano-secure-vault/
├── .github/
│   └── workflows/
│       └── continuous-integration.yml
├── validators/
│   └── vault.ak
├── lib/
├── env/
├── aiken.toml
├── aiken.lock
├── plutus.json
├── .gitignore
└── README.md
```

## Getting Started

Install [Aiken](https://aiken-lang.org/) and clone the repository.

Run the tests:

```bash
aiken check
```

Build the validator:

```bash
aiken build
```

## Current Test Status

The current validator has **9 passing tests**, covering:

- Valid partial withdrawals.
- Unauthorized withdrawal rejection.
- Insufficient balance rejection.
- Missing owner payout rejection.
- Incorrect remaining balance rejection.
- Native token preservation.
- Invalid withdrawal amounts.

## Project Status

**In development.**

The current implementation is a local validator prototype. Testnet integration, off-chain transaction construction, and a user interface are planned.

This project is not audited and is not intended for real funds or production use.

## Roadmap

- [x] Initial Aiken validator.
- [x] Owner signature validation.
- [x] Partial withdrawal logic.
- [x] Native token preservation.
- [x] Initial automated tests.
- [ ] Additional security tests.
- [ ] Python and PyCardano integration.
- [ ] Cardano Preview Testnet deployment.
- [ ] Streamlit user interface.
- [ ] Documentation and demonstration.

## Author

Developed as a hands-on project to build practical skills in Cardano smart contract development and blockchain security.