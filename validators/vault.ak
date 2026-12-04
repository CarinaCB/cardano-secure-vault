use aiken/collection/list
use aiken/crypto.{VerificationKeyHash}
use cardano/address.{Address, Script, VerificationKey}
use cardano/assets.{
  Assets, difference, from_asset, from_lovelace, lovelace_of, merge,
}
use cardano/script_context.{ScriptContext}
use cardano/transaction.{
  InlineDatum, Input, Output, OutputReference, Transaction, find_input,
}

pub type VaultDatum {
  owner: VerificationKeyHash,
}

pub type VaultRedeemer {
  Withdraw { amount: Int }
}

fn mock_vault_output(datum: VaultDatum, value: Assets) -> Output {
  Output {
    address: Address {
      payment_credential: Script(
        #"00000000000000000000000000000000000000000000000000000056",
      ),
      stake_credential: None,
    },
    value,
    datum: InlineDatum(datum),
    reference_script: None,
  }
}

fn mock_owner_output(datum: VaultDatum, value: Assets) -> Output {
  Output {
    address: Address {
      payment_credential: VerificationKey(datum.owner),
      stake_credential: None,
    },
    value,
    datum: InlineDatum(datum),
    reference_script: None,
  }
}

fn is_valid_continuation(
  output: Output,
  own_output: Output,
  datum: VaultDatum,
  amount: Int,
) -> Bool {
  let same_datum = when output.datum is {
    InlineDatum(output_data) -> {
      expect output_datum: VaultDatum = output_data
      output_datum == datum
    }
    _ -> False
  }

  let expected_value = difference(own_output.value, from_lovelace(amount))

  and {
    output.address == own_output.address,
    output.value == expected_value,
    same_datum,
  }
}

fn is_valid_owner_payout(
  output: Output,
  owner: VerificationKeyHash,
  amount: Int,
) -> Bool {
  and {
    output.address.payment_credential == VerificationKey(owner),
    lovelace_of(output.value) >= amount,
  }
}

validator vault {
  spend(
    datum: Option<VaultDatum>,
    redeemer: VaultRedeemer,
    own_ref: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum
    expect Some(own_input) = find_input(self.inputs, own_ref)
    let Withdraw { amount } = redeemer

    let owner_signed = list.has(self.extra_signatories, datum.owner)

    let valid_amount = and {
      amount > 0,
      amount < lovelace_of(own_input.output.value),
    }

    let vault_output_count = list.count(
      self.outputs,
      fn(output) {
        output.address.payment_credential == own_input.output.address.payment_credential
      },
    )

    let vault_continuation_count = list.count(
      self.outputs,
      fn(output) {
        is_valid_continuation(output, own_input.output, datum, amount)
      },
    )

    let vault_continues = and {
      vault_output_count == 1,
      vault_continuation_count == 1,
    }

    let owner_payout_count = list.count(
      self.outputs,
      fn(output) { is_valid_owner_payout(output, datum.owner, amount) },
    )

    let owner_receives_funds = owner_payout_count == 1

    and {
      owner_signed,
      valid_amount,
      vault_continues,
      owner_receives_funds,
    }
  }

  else(_ctx: ScriptContext) {
    False
  }
}

test vault_accepts_valid_partial_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(70_000_000))

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_unauthorized_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(70_000_000))

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [],
    },
  )
}

test vault_rejects_withdrawal_above_balance() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(0))

  let payout_output = mock_owner_output(datum, from_lovelace(110_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 110_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_missing_owner_payout() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(70_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_incorrect_remaining_balance() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let incorrect_continuation = mock_vault_output(
    datum,
    from_lovelace(60_000_000),
  )

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [incorrect_continuation, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_preserves_native_tokens_during_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let policy_id = #"00000000000000000000000000000000000000000000000000000000"

  let token_name = #"544f4b454e"

  let original_value = merge(
    from_lovelace(100_000_000),
    from_asset(policy_id, token_name, 1),
  )

  let remaining_value = merge(
    from_lovelace(70_000_000),
    from_asset(policy_id, token_name, 1),
  )

  let original_output = mock_vault_output(datum, original_value)

  let continuation_output = mock_vault_output(datum, remaining_value)

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_native_token_loss_during_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let policy_id = #"00000000000000000000000000000000000000000000000000000000"

  let token_name = #"544f4b454e"

  let original_value = merge(
    from_lovelace(100_000_000),
    from_asset(policy_id, token_name, 1),
  )

  // El saldo restante pierde el token.
  let incorrect_remaining_value = from_lovelace(70_000_000)

  let original_output = mock_vault_output(datum, original_value)

  let incorrect_continuation = mock_vault_output(
    datum,
    incorrect_remaining_value,
  )

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [incorrect_continuation, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_zero_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let payout_output = mock_owner_output(datum, from_lovelace(5_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 0 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_negative_withdrawal() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let payout_output = mock_owner_output(datum, from_lovelace(5_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: -10_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_duplicate_owner_payouts() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output = mock_vault_output(datum, from_lovelace(70_000_000))

  let payout_output_1 = mock_owner_output(datum, from_lovelace(30_000_000))

  let payout_output_2 = mock_owner_output(datum, from_lovelace(30_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output, payout_output_1, payout_output_2],
      extra_signatories: [datum.owner],
    },
  )
}

test vault_rejects_duplicate_continuations() {
  let datum = VaultDatum {
    owner: #"00000000000000000000000000000000000000000000000000000000",
  }

  let placeholder_utxo = OutputReference { transaction_id: "", output_index: 0 }

  let original_output = mock_vault_output(datum, from_lovelace(100_000_000))

  let continuation_output_1 = mock_vault_output(
    datum,
    from_lovelace(70_000_000),
  )

  let continuation_output_2 = mock_vault_output(
    datum,
    from_lovelace(70_000_000),
  )

  let payout_output = mock_owner_output(datum, from_lovelace(30_000_000))

  !vault.spend(
    Some(datum),
    Withdraw { amount: 30_000_000 },
    placeholder_utxo,
    Transaction {
      ..transaction.placeholder,
      inputs: [
        Input { output_reference: placeholder_utxo, output: original_output },
      ],
      outputs: [continuation_output_1, continuation_output_2, payout_output],
      extra_signatories: [datum.owner],
    },
  )
}
