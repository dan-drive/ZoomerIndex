# ZoomerIndex

Gen Z consumption pattern analytics tokenized as tradeable synthetic assets on the Stacks blockchain.

## Overview

ZoomerIndex is a smart contract platform that enables the creation, trading, and tracking of synthetic assets representing Gen Z consumption patterns. The platform tokenizes consumption indices, allowing users to speculate on and invest in various consumption trends through a decentralized marketplace with dynamic pricing mechanisms.

## Features

- **Index Creation**: Create custom consumption pattern indices with configurable parameters
- **Fungible Token Standard**: Built on Stacks fungible token protocol for seamless trading
- **Dynamic Pricing**: Automated bonding curve mechanism adjusts prices based on supply and demand
- **Trading Platform**: Buy and sell index shares with transparent price discovery
- **Holdings Tracking**: Comprehensive tracking of user positions across multiple indices
- **Price History**: Automated price snapshots for historical analysis
- **Volume Analytics**: Real-time trading volume monitoring per index
- **Access Control**: Creator-controlled index activation with owner-only administrative functions
- **Market Capitalization**: Built-in market cap calculations for each index

## Technical Specifications

### Blockchain Details
- **Platform**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Token Standard**: Fungible Token (FT)
- **Epoch**: Latest

### Contract Components

**Token Definition**
- `zoomer-index-token`: Fungible token representing shares across all indices

**Data Structures**
- `consumption-indices`: Stores index metadata and current state
- `user-index-holdings`: Tracks user positions per index
- `index-trading-volume`: Records cumulative trading volume
- `price-snapshots`: Historical price data at 10-block intervals

**Key Parameters**
- Platform Fee: 2% (configurable by contract owner)
- Price Floor: 50% of base price
- Price Impact: 0.1% per share traded
- Snapshot Interval: Every 10 blocks

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm (for testing and deployment)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ZoomerIndex.git
cd ZoomerIndex
```

2. Navigate to the contract directory:
```bash
cd ZoomerIndex_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Creating a Consumption Index

Create a new index representing a specific Gen Z consumption pattern:

```clarity
(contract-call? .ZoomerIndex create-index
    "TikTok Merch Trend"
    "Social Media"
    u1000000
    u10000)
```

Parameters:
- Name: "TikTok Merch Trend" (max 50 characters)
- Category: "Social Media" (max 30 characters)
- Base Price: 1,000,000 microSTX
- Initial Supply: 10,000 shares

### Buying Index Shares

Purchase shares of an existing index:

```clarity
(contract-call? .ZoomerIndex buy-index-shares u0 u100)
```

This buys 100 shares of index ID 0 at the current market price.

### Selling Index Shares

Sell your holdings:

```clarity
(contract-call? .ZoomerIndex sell-index-shares u0 u50)
```

This sells 50 shares of index ID 0.

### Querying Index Information

Get detailed information about an index:

```clarity
(contract-call? .ZoomerIndex get-index-info u0)
```

Returns:
- name: Index name
- category: Category classification
- creator: Principal address of creator
- base-price: Initial price
- current-price: Current market price
- total-supply: Total shares outstanding
- created-at: Block height at creation
- active: Trading status

### Checking User Holdings

View your position in a specific index:

```clarity
(contract-call? .ZoomerIndex get-user-holdings tx-sender u0)
```

### Market Capitalization

Calculate the total market cap of an index:

```clarity
(contract-call? .ZoomerIndex get-index-market-cap u0)
```

Returns: current-price * total-supply

## Contract Functions Documentation

### Public Functions

#### create-index
```clarity
(define-public (create-index (name (string-ascii 50)) (category (string-ascii 30)) (base-price uint) (initial-supply uint)))
```
Creates a new consumption pattern index. The creator receives the initial supply of tokens.

**Parameters:**
- `name`: Index identifier (1-50 characters)
- `category`: Classification category (1-30 characters)
- `base-price`: Starting price in microSTX (must be > 0)
- `initial-supply`: Initial token allocation (must be > 0)

**Returns:** `(ok index-id)` or error

**Errors:**
- `err-invalid-price`: Base price is zero
- `err-invalid-amount`: Initial supply is zero

---

#### buy-index-shares
```clarity
(define-public (buy-index-shares (index-id uint) (shares uint)))
```
Purchases shares of an active index. New tokens are minted, and price increases based on demand.

**Parameters:**
- `index-id`: Target index identifier
- `shares`: Number of shares to purchase (must be > 0)

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Index does not exist
- `err-unauthorized`: Index is inactive
- `err-invalid-amount`: Shares is zero

---

#### sell-index-shares
```clarity
(define-public (sell-index-shares (index-id uint) (shares uint)))
```
Sells shares back to the market. Tokens are burned, and price decreases based on supply.

**Parameters:**
- `index-id`: Target index identifier
- `shares`: Number of shares to sell (must be > 0)

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Index does not exist or user has no holdings
- `err-unauthorized`: Index is inactive
- `err-insufficient-balance`: Insufficient shares owned
- `err-invalid-amount`: Shares is zero

---

#### toggle-index-status
```clarity
(define-public (toggle-index-status (index-id uint)))
```
Activates or deactivates an index. Only callable by index creator.

**Parameters:**
- `index-id`: Target index identifier

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Index does not exist
- `err-owner-only`: Caller is not the index creator

---

#### set-platform-fee
```clarity
(define-public (set-platform-fee (new-fee uint)))
```
Updates the platform fee percentage. Only callable by contract owner.

**Parameters:**
- `new-fee`: New fee percentage

**Returns:** `(ok true)` or error

**Errors:**
- `err-owner-only`: Caller is not the contract owner

---

### Read-Only Functions

#### get-index-info
```clarity
(define-read-only (get-index-info (index-id uint)))
```
Retrieves complete information about an index.

**Returns:** Optional index data structure

---

#### get-user-holdings
```clarity
(define-read-only (get-user-holdings (user principal) (index-id uint)))
```
Returns the number of shares a user holds for a specific index.

**Returns:** `{ shares: uint }`

---

#### get-trading-volume
```clarity
(define-read-only (get-trading-volume (index-id uint)))
```
Returns the cumulative trading volume for an index.

**Returns:** `{ volume: uint }`

---

#### get-price-snapshot
```clarity
(define-read-only (get-price-snapshot (index-id uint) (block uint)))
```
Retrieves historical price data at a specific block height.

**Returns:** Optional `{ price: uint }`

---

#### get-balance
```clarity
(define-read-only (get-balance (user principal)))
```
Returns the total token balance across all indices for a user.

**Returns:** `(ok uint)`

---

#### get-index-count
```clarity
(define-read-only (get-index-count))
```
Returns the total number of indices created.

**Returns:** `(ok uint)`

---

#### get-platform-fee
```clarity
(define-read-only (get-platform-fee))
```
Returns the current platform fee percentage.

**Returns:** `(ok uint)`

---

#### get-index-market-cap
```clarity
(define-read-only (get-index-market-cap (index-id uint)))
```
Calculates market capitalization (current-price * total-supply).

**Returns:** `(ok uint)` or error

**Errors:**
- `err-not-found`: Index does not exist

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test in the REPL:
```clarity
(contract-call? .ZoomerIndex create-index "Test Index" "Testing" u1000 u100)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure sufficient STX in deployment wallet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

## Security Notes

### Implemented Security Measures

1. **Access Control**: Creator-only and owner-only functions protected with assertions
2. **Input Validation**: All inputs validated for positive values and reasonable bounds
3. **Balance Checks**: Insufficient balance protection on sell operations
4. **State Verification**: Index existence and active status verified before operations
5. **Price Floor**: Minimum price set at 50% of base price to prevent value collapse

### Potential Risks

1. **Price Manipulation**: Large trades can significantly impact prices due to bonding curve
2. **Creator Control**: Index creators can disable trading at any time
3. **No Liquidity Guarantees**: Token burning on sales means no external liquidity pool
4. **Precision Limits**: Price calculations use integer math with potential rounding errors

### Best Practices

- Start with small test transactions on testnet
- Monitor price impact before large trades
- Verify index status before purchasing
- Review index creator reputation before investing
- Understand that this is experimental DeFi infrastructure

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk in production environments.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract/index owner |
| u101 | err-not-found | Index or holdings not found |
| u102 | err-unauthorized | Index inactive or unauthorized operation |
| u103 | err-insufficient-balance | Insufficient shares to complete sale |
| u104 | err-invalid-amount | Invalid amount (zero or negative) |
| u105 | err-index-exists | Index already exists (reserved) |
| u106 | err-invalid-price | Invalid price value (zero or negative) |

## Development

### Running Tests

```bash
clarinet test
```

### Code Analysis

```bash
clarinet check
```

### Project Structure

```
ZoomerIndex/
├── README.md
└── ZoomerIndex_contract/
    ├── contracts/
    │   └── ZoomerIndex.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── Clarinet.toml
    ├── package.json
    └── tsconfig.json
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is available for use under standard open-source terms. Review the license file for specific details.

## Contact and Support

For questions, issues, or feature requests, please open an issue in the GitHub repository.

## Disclaimer

This smart contract is provided as-is without warranties. Cryptocurrency investments carry significant risk. Users are responsible for understanding the contract code and associated risks before interacting with deployed instances. The creators assume no liability for financial losses resulting from use of this contract.
