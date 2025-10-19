# Carbon Bridge

A Clarity smart contract for cross-chain carbon credit transfers on the Stacks blockchain. This bridge enables users to lock carbon credits on Stacks and unlock them on other supported blockchain networks, facilitating seamless interoperability in the carbon credit ecosystem.

## Overview

The Carbon Bridge contract provides a secure and efficient mechanism for transferring carbon credits across different blockchain networks. Users can lock their credits on the Stacks blockchain to initiate a transfer, and authorized validators confirm the transfer completion on the destination chain, allowing recipients to unlock their credits.

## Features

- **Cross-Chain Transfer Support**: Lock carbon credits on Stacks and transfer them to Ethereum, Polygon, or Binance Smart Chain
- **Validator-Based Security**: Authorized validators confirm cross-chain transfers to prevent fraud
- **Transfer Management**: Users can initiate, track, and cancel pending transfers
- **Configurable Bridge**: Admin controls for pausing the bridge, managing validators, and adding supported chains
- **Double-Spend Protection**: Prevents the same transfer from being processed multiple times using hash-based verification
- **Amount Validation**: Enforces minimum and maximum transfer amounts for safety
- **Comprehensive Statistics**: Real-time tracking of total locked/unlocked credits and transfer counts

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Version**: 1.0.0

### Transfer Limits

- **Minimum Transfer Amount**: 1 carbon credit
- **Maximum Transfer Amount**: 1,000,000 carbon credits

### Supported Chains

By default, the following chains are supported:
- Ethereum
- Polygon
- Binance Smart Chain

Additional chains can be added by the contract owner.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/carbon-bridge.git
cd carbon-bridge
```

2. Navigate to the contract directory:
```bash
cd carbon-bridge_contract
```

3. Install dependencies (if using the Node.js test environment):
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Lock Credits for Cross-Chain Transfer

Initiate a transfer by locking carbon credits on Stacks:

```clarity
(contract-call? .carbon-bridge lock-credits
    u100                           ;; amount: 100 credits
    "0xRecipientAddressOnTargetChain"  ;; recipient address
    "ethereum"                     ;; target chain
)
```

**Returns**: Transfer ID (nonce) on success

### Unlock Credits (Validator Only)

Validators confirm incoming transfers from other chains:

```clarity
(contract-call? .carbon-bridge unlock-credits
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient principal
    u100                                          ;; amount
    "ethereum"                                    ;; source chain
    0x1234567890abcdef...                        ;; transfer hash
)
```

### Cancel a Pending Transfer

Users can cancel their own transfers before they are processed:

```clarity
(contract-call? .carbon-bridge cancel-transfer u5)  ;; transfer-id
```

### Query User Balance

Check how many credits a user has locked in the bridge:

```clarity
(contract-call? .carbon-bridge get-user-balance
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

### Get Transfer Details

Retrieve information about a specific transfer:

```clarity
(contract-call? .carbon-bridge get-transfer u5)  ;; transfer-id
```

### Get Bridge Statistics

View overall bridge metrics:

```clarity
(contract-call? .carbon-bridge get-bridge-stats)
```

**Returns**:
```clarity
{
    total-locked: uint,
    total-unlocked: uint,
    transfer-count: uint,
    is-paused: bool
}
```

## Contract Functions Documentation

### Public Functions

#### lock-credits
```clarity
(lock-credits (amount uint) (recipient (string-ascii 64)) (target-chain (string-ascii 32)))
```
Locks carbon credits to initiate a cross-chain transfer.

**Parameters**:
- `amount`: Number of carbon credits to lock
- `recipient`: Recipient address on the target chain (64-character ASCII string)
- `target-chain`: Name of the destination blockchain (32-character ASCII string)

**Returns**: Transfer ID (uint) on success

**Errors**:
- `ERR-BRIDGE-PAUSED` (u106): Bridge is currently paused
- `ERR-INVALID-AMOUNT` (u101): Amount outside allowed range
- `ERR-INVALID-CHAIN` (u105): Target chain not supported
- `ERR-INVALID-RECIPIENT` (u107): Empty recipient address

#### unlock-credits
```clarity
(unlock-credits (recipient principal) (amount uint) (source-chain (string-ascii 32)) (transfer-hash (buff 32)))
```
Unlocks carbon credits from a cross-chain transfer. Only callable by authorized validators.

**Parameters**:
- `recipient`: Stacks address to receive the unlocked credits
- `amount`: Number of carbon credits to unlock
- `source-chain`: Name of the source blockchain
- `transfer-hash`: Unique hash identifying the transfer on the source chain

**Returns**: `true` on success

**Errors**:
- `ERR-NOT-AUTHORIZED` (u100): Caller is not an authorized validator
- `ERR-BRIDGE-PAUSED` (u106): Bridge is currently paused
- `ERR-INVALID-AMOUNT` (u101): Amount below minimum
- `ERR-INVALID-CHAIN` (u105): Source chain not supported
- `ERR-TRANSFER-ALREADY-PROCESSED` (u103): Transfer already processed
- `ERR-INSUFFICIENT-BALANCE` (u102): Recipient has insufficient locked balance

#### cancel-transfer
```clarity
(cancel-transfer (transfer-id uint))
```
Cancels a pending transfer and refunds the locked credits. Only the original sender can cancel.

**Parameters**:
- `transfer-id`: ID of the transfer to cancel

**Returns**: `true` on success

**Errors**:
- `ERR-TRANSFER-NOT-FOUND` (u104): Transfer ID does not exist
- `ERR-NOT-AUTHORIZED` (u100): Caller is not the transfer sender
- `ERR-TRANSFER-ALREADY-PROCESSED` (u103): Transfer already processed

### Administrative Functions

#### set-validator
```clarity
(set-validator (validator principal) (authorized bool))
```
Adds or removes an authorized validator. Only callable by contract owner.

**Parameters**:
- `validator`: Principal address of the validator
- `authorized`: `true` to authorize, `false` to revoke

#### set-supported-chain
```clarity
(set-supported-chain (chain (string-ascii 32)) (supported bool))
```
Adds or removes a supported blockchain. Only callable by contract owner.

**Parameters**:
- `chain`: Name of the blockchain (32-character ASCII string)
- `supported`: `true` to add, `false` to remove

#### set-bridge-paused
```clarity
(set-bridge-paused (paused bool))
```
Pauses or unpauses the bridge. Only callable by contract owner.

**Parameters**:
- `paused`: `true` to pause, `false` to unpause

### Read-Only Functions

#### get-user-balance
```clarity
(get-user-balance (user principal))
```
Returns the amount of credits a user has locked in the bridge.

#### get-transfer
```clarity
(get-transfer (transfer-id uint))
```
Returns transfer details for a given transfer ID.

#### is-transfer-processed
```clarity
(is-transfer-processed (transfer-hash (buff 32)))
```
Checks if an incoming transfer has already been processed.

#### is-validator
```clarity
(is-validator (address principal))
```
Checks if an address is an authorized validator.

#### is-chain-supported
```clarity
(is-chain-supported (chain (string-ascii 32)))
```
Checks if a blockchain is supported for transfers.

#### get-bridge-stats
```clarity
(get-bridge-stats)
```
Returns overall bridge statistics.

#### get-current-nonce
```clarity
(get-current-nonce)
```
Returns the current transfer nonce (next transfer ID).

#### is-bridge-paused
```clarity
(is-bridge-paused)
```
Returns whether the bridge is currently paused.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .carbon-bridge get-bridge-stats)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --mainnet
```

3. After deployment, configure the contract:
   - Add authorized validators using `set-validator`
   - Configure supported chains using `set-supported-chain` (if needed)
   - Test with small amounts before full operation

## Security Notes

### For Users

- **Verify Recipient Addresses**: Double-check recipient addresses before locking credits. Transfers cannot be reversed once processed on the target chain.
- **Monitor Transfer Status**: Track your transfers using the transfer ID returned by `lock-credits`.
- **Cancel if Needed**: You can cancel pending transfers before they are processed on the destination chain.
- **Check Supported Chains**: Ensure your target chain is supported before initiating a transfer.

### For Validators

- **Secure Private Keys**: Validator keys must be stored securely as they control the unlocking of credits.
- **Verify Cross-Chain Events**: Always verify transfer events on source chains before calling `unlock-credits`.
- **Prevent Double-Processing**: The contract prevents double-processing, but validators should maintain their own records.
- **Monitor Gas Costs**: Consider gas costs when confirming transfers on destination chains.

### For Contract Owners

- **Validator Management**: Only authorize trusted validators. Validators have significant control over the bridge.
- **Emergency Pause**: Use `set-bridge-paused` to halt operations if suspicious activity is detected.
- **Chain Configuration**: Only add chains with reliable infrastructure and established cross-chain communication.
- **Regular Audits**: Monitor bridge statistics and user balances regularly for anomalies.

### Known Considerations

- **Validator Trust Model**: The bridge relies on authorized validators to confirm cross-chain transfers. Use a multi-validator setup in production.
- **Transfer Finality**: Ensure sufficient block confirmations on source chains before validators unlock credits.
- **No Token Integration**: This contract tracks credit balances but does not integrate with a specific token contract. Integrate with a carbon credit token for production use.
- **Off-Chain Coordination**: Cross-chain communication requires off-chain validators monitoring multiple chains.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Amount outside allowed range |
| u102 | ERR-INSUFFICIENT-BALANCE | User has insufficient locked credits |
| u103 | ERR-TRANSFER-ALREADY-PROCESSED | Transfer has already been processed |
| u104 | ERR-TRANSFER-NOT-FOUND | Transfer ID does not exist |
| u105 | ERR-INVALID-CHAIN | Chain is not supported |
| u106 | ERR-BRIDGE-PAUSED | Bridge is currently paused |
| u107 | ERR-INVALID-RECIPIENT | Recipient address is invalid |

## Project Structure

```
carbon-bridge/
├── carbon-bridge_contract/
│   ├── contracts/
│   │   └── carbon-bridge.clar    # Main contract
│   ├── settings/
│   │   ├── Devnet.toml           # Development configuration
│   │   ├── Testnet.toml          # Testnet configuration
│   │   └── Mainnet.toml          # Mainnet configuration
│   ├── Clarinet.toml             # Project configuration
│   ├── package.json              # Node.js dependencies
│   └── tsconfig.json             # TypeScript configuration
└── README.md                     # This file
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Write tests for new functionality
4. Ensure all tests pass: `clarinet test`
5. Commit your changes: `git commit -m 'Add feature'`
6. Push to the branch: `git push origin feature/your-feature`
7. Submit a pull request

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain to support the decentralized carbon credit economy.
