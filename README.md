# Terra Chain - Fractional Real Estate Ownership Smart Contract

Terra Chain is a revolutionary smart contract built on the Stacks blockchain that enables fractional ownership of real estate properties with liquid secondary markets and an integrated on-chain reputation system.

## Overview

The Terra Chain smart contract allows property owners to tokenize their real estate assets into fractional shares, enabling smaller investors to participate in real estate markets. The platform includes a built-in marketplace for trading these fractional tokens and maintains on-chain reputation scores to build trust within the ecosystem.

## Key Features

### 🏠 **Property Tokenization**
- Convert real estate properties into fractional tokens
- Set custom token supply and pricing
- Maintain property metadata on-chain
- Enable/disable property trading status

### 💰 **Fractional Ownership**
- Purchase fractional shares of real estate properties
- Track individual ownership balances
- Direct purchases from property owners
- Automatic balance management

### 🏪 **Liquid Secondary Markets**
- Create sell orders with custom pricing
- Execute buy orders from active listings
- Cancel pending orders
- Real-time order book management

### ⭐ **Reputation System**
- On-chain reputation scores (0-1000 scale)
- Transaction history tracking
- Success rate calculations
- Volume-based reputation bonuses
- Automatic reputation updates

## Smart Contract Architecture

### Core Data Structures

#### Properties
```clarity
{
  owner: principal,
  name: string-ascii,
  description: string-ascii,
  total-tokens: uint,
  price-per-token: uint,
  is-active: bool,
  created-at: uint
}
```

#### Token Balances
```clarity
{
  property-id: uint,
  owner: principal,
  balance: uint
}
```

#### Market Orders
```clarity
{
  property-id: uint,
  seller: principal,
  buyer: optional principal,
  tokens: uint,
  price-per-token: uint,
  is-active: bool,
  created-at: uint
}
```

#### User Reputation
```clarity
{
  score: uint,
  total-transactions: uint,
  successful-transactions: uint,
  total-volume: uint,
  last-updated: uint
}
```

## Main Functions

### Property Management

#### `create-property`
Creates a new tokenized property for fractional ownership.

**Parameters:**
- `name`: Property name (max 64 characters)
- `description`: Property description (max 256 characters)
- `total-tokens`: Total number of fractional tokens
- `price-per-token`: Initial price per token in STX

**Returns:** Property ID

```clarity
(create-property "Luxury Apartment NYC" "Prime location in Manhattan" u1000 u100)
```

#### `buy-tokens`
Purchase fractional tokens directly from the property owner.

**Parameters:**
- `property-id`: ID of the property
- `tokens`: Number of tokens to purchase

**Returns:** Number of tokens purchased

```clarity
(buy-tokens u1 u50)
```

### Market Operations

#### `create-sell-order`
List tokens for sale on the secondary market.

**Parameters:**
- `property-id`: ID of the property
- `tokens`: Number of tokens to sell
- `price-per-token`: Asking price per token in STX

**Returns:** Order ID

```clarity
(create-sell-order u1 u25 u120)
```

#### `execute-buy-order`
Purchase tokens from an existing sell order.

**Parameters:**
- `order-id`: ID of the sell order

**Returns:** Order ID

```clarity
(execute-buy-order u1)
```

#### `cancel-sell-order`
Cancel an active sell order (seller only).

**Parameters:**
- `order-id`: ID of the order to cancel

**Returns:** Order ID

```clarity
(cancel-sell-order u1)
```

### Read-Only Functions

#### `get-property`
Retrieve property details by ID.

```clarity
(get-property u1)
```

#### `get-token-balance`
Check token balance for a specific user and property.

```clarity
(get-token-balance u1 'SP1234...)
```

#### `get-market-order`
Get details of a specific market order.

```clarity
(get-market-order u1)
```

#### `get-user-reputation`
Retrieve reputation information for a user.

```clarity
(get-user-reputation 'SP1234...)
```

## Reputation System

The reputation system is designed to build trust and incentivize good behavior within the Terra Chain ecosystem.

### Reputation Score Calculation

The reputation score (0-1000) is calculated using:
- **Success Rate**: (Successful transactions / Total transactions) × 100
- **Volume Bonus**: min(Total volume / 1000, 50)
- **Final Score**: min(Success Rate + Volume Bonus, 1000)

### Transaction Types Tracked
- `property-creation`: Creating new tokenized properties
- `token-purchase`: Buying tokens directly from owners
- `token-sale`: Selling tokens directly to buyers
- `market-buy`: Purchasing from secondary market
- `market-sell`: Selling on secondary market

### Reputation Benefits
Higher reputation scores indicate:
- More reliable trading partners
- Greater transaction volume
- Consistent successful transactions
- Long-term platform engagement

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Requested resource not found |
| u102 | `err-insufficient-balance` | Insufficient token or STX balance |
| u103 | `err-invalid-amount` | Invalid amount specified |
| u104 | `err-unauthorized` | Unauthorized action |
| u105 | `err-property-not-active` | Property is not currently active |
| u106 | `err-invalid-reputation` | Invalid reputation operation |

## Deployment

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Stacks wallet configured
- STX tokens for deployment

### Local Testing
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local development network
clarinet integrate
```

### Mainnet Deployment
```bash
# Deploy to Stacks mainnet
clarinet deploy --network=mainnet
```

## Usage Examples

### Creating a Property
```javascript
// Using @stacks/transactions
const tx = await makeContractCall({
  contractAddress: 'SP...',
  contractName: 'terra-chain',
  functionName: 'create-property',
  functionArgs: [
    stringAsciiCV('Luxury Condo'),
    stringAsciiCV('Downtown penthouse with city views'),
    uintCV(1000),
    uintCV(500)
  ],
  senderKey: privateKey,
  network: new StacksMainnet()
});
```

### Buying Tokens
```javascript
const tx = await makeContractCall({
  contractAddress: 'SP...',
  contractName: 'terra-chain',
  functionName: 'buy-tokens',
  functionArgs: [
    uintCV(1), // property-id
    uintCV(50) // tokens
  ],
  senderKey: privateKey,
  network: new StacksMainnet()
});
```

### Creating Market Order
```javascript
const tx = await makeContractCall({
  contractAddress: 'SP...',
  contractName: 'terra-chain',
  functionName: 'create-sell-order',
  functionArgs: [
    uintCV(1),   // property-id
    uintCV(25),  // tokens
    uintCV(550)  // price-per-token
  ],
  senderKey: privateKey,
  network: new StacksMainnet()
});
```

## Security Considerations

### Access Control
- Property owners can toggle their property's active status
- Only token holders can create sell orders for their tokens
- Sellers cannot buy their own orders

### Balance Verification
- All token transfers verify sufficient balances
- STX payments are handled atomically
- Failed transactions revert all state changes

### Reputation Integrity
- Reputation updates are automatic and tamper-proof
- Transaction history is immutable
- Scores are calculated consistently

## Development Roadmap

### Phase 1 (Current)
- ✅ Basic property tokenization
- ✅ Fractional ownership system
- ✅ Secondary market functionality
- ✅ On-chain reputation system

### Phase 2 (Planned)
- [ ] Multi-property portfolios
- [ ] Governance token integration
- [ ] Yield distribution mechanisms
- [ ] Advanced market features (limit orders, auctions)

### Phase 3 (Future)
- [ ] Cross-chain compatibility
- [ ] DeFi integrations
- [ ] Property management tools
- [ ] Mobile application

## Contributing

Contributions to Terra Chain are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests
4. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
