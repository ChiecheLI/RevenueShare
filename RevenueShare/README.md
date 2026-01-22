# RevenueShare Protocol

**Collaborative Earnings Distribution Platform on Stacks**

RevenueShare is a decentralized smart contract protocol that enables transparent revenue sharing and partner compensation on the Stacks blockchain. Built with Clarity, it provides trustless infrastructure for managing collaborative earnings, partnership payouts, and multi-party revenue distribution.

## Overview

RevenueShare allows businesses and creators to establish revenue channels that automatically distribute earnings to partners based on predefined percentage allocations. The protocol supports both simple single-partner channels and sophisticated multi-partner distribution schemes.

## Key Features

- **Revenue Channel Management**: Establish automated earnings channels with customizable percentage splits
- **Multi-Partner Distribution**: Create distribution schemes that allocate revenue across up to 10 partners
- **Transparent Payout Tracking**: Complete on-chain history of all revenue distributions and payouts
- **Partner Accounts**: Track total earnings and payout metrics for all participants
- **Configurable Platform Commission**: Adjustable commission structure (default 2.5%, max 10%)
- **Flexible Revenue Splits**: Support for earnings percentages up to 50% per single channel

## Core Concepts

### Revenue Channels
A revenue channel represents a configured earnings pathway where a percentage of incoming revenue is automatically allocated to a designated partner. Each channel tracks:
- Partner wallet address
- Earnings percentage (in basis points)
- Total channel revenue processed
- Total payouts distributed

### Distribution Schemes
Distribution schemes enable complex multi-partner arrangements where a single revenue event is automatically divided among multiple partners according to preset percentages. All earnings percentages must sum to exactly 100%.

### Partner Accounts
Every participant has an account that maintains:
- Total earnings across all channels
- Number of payouts received
- Account active status

## Getting Started

### Prerequisites
- Stacks wallet with STX balance
- Clarity development environment (optional for testing)

### Setup

1. **Register as a Partner**
```clarity
(contract-call? .revenueshare register-partner)
```

2. **Setup a Revenue Channel**
```clarity
(contract-call? .revenueshare setup-revenue-channel 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; channel-key
    u3000)  ;; 30% earnings
```

3. **Process Revenue**
```clarity
(contract-call? .revenueshare process-channel-revenue
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; channel-key
    u10000000  ;; 10 STX
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)  ;; recipient-wallet
```

### Creating Distribution Schemes

For scenarios requiring multiple partners:

```clarity
(contract-call? .revenueshare create-distribution-scheme
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; channel-key
    (list 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE 
          'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
          'SP2ZD731ANQZT6J4K3F5N8A40ZXWXC1XFXHVVQFKE)  ;; partners
    (list u4000 u3500 u2500))  ;; 40%, 35%, and 25% split
```

## Function Reference

### Read-Only Functions

- `get-partner-account(principal)`: Retrieve partner account information
- `get-revenue-channel-info(principal)`: Get revenue channel configuration
- `get-distribution-scheme-info(principal, uint)`: Get distribution scheme details
- `get-platform-commission()`: Get current platform commission
- `calculate-earnings(uint, uint)`: Calculate earnings amount
- `get-payout-record(principal, uint)`: Retrieve payout history
- `get-record-count(principal)`: Get total payout count

### Public Functions

- `register-partner()`: Register a new partner account
- `setup-revenue-channel(principal, uint)`: Create a new revenue channel
- `update-earnings-percentage(principal, uint)`: Modify channel earnings percentage
- `create-distribution-scheme(principal, list, list)`: Set up multi-partner distribution
- `process-channel-revenue(principal, uint, principal)`: Execute single-channel payout
- `process-scheme-revenue(principal, uint, uint, principal)`: Execute scheme-based payout
- `deactivate-distribution-scheme(principal, uint)`: Disable a distribution scheme

### Admin Functions

- `adjust-platform-commission(uint)`: Modify platform commission (owner only)

## Technical Details

### Basis Points
All percentages use basis points for precision:
- 100 basis points = 1%
- 1000 basis points = 10%
- 10000 basis points = 100%

### Commission Structure
The protocol charges a commission on all processed revenue:
- Default: 250 basis points (2.5%)
- Maximum: 1000 basis points (10%)
- Collected by platform owner

### Constraints
- Maximum single channel earnings: 50% (5000 basis points)
- Maximum partners per distribution scheme: 10
- Distribution scheme percentages must sum to exactly 100%

## Use Cases

- **Content Creator Platforms**: Automatically split subscription revenue with creators
- **Partnership Agreements**: Manage ongoing revenue sharing between business partners
- **Influencer Marketing**: Distribute brand deal earnings among team members
- **Collaborative Projects**: Split project revenue among contributors
- **Licensing Agreements**: Automate royalty payments to licensors

## Security Considerations

- Only channel partners can modify their earnings percentages
- Distribution schemes can be deactivated but not deleted
- All transfers are executed atomically
- Payout history is permanently stored on-chain
- Platform commission adjustments restricted to owner address

## Development

### Testing
Deploy to testnet and test all functions:
```bash
clarinet console
```

### Deployment
Deploy to mainnet using your preferred deployment tool:
```bash
clarinet deploy --network mainnet
```

## Example Workflows

### Single Partner Channel
1. Partner registers account
2. Partner sets up revenue channel with 25% earnings
3. Revenue processor executes payment through channel
4. Earnings automatically transferred to partner
5. Payout recorded on-chain

### Multi-Partner Distribution
1. Creator sets up distribution scheme (e.g., 40/35/25 split)
2. Revenue processor executes payment using scheme
3. Funds automatically divided among all partners
4. Each partner's account updated with earnings
5. Complete payout history maintained

## Best Practices

- Always verify channel configurations before processing large revenues
- Use distribution schemes for consistent multi-partner arrangements
- Monitor partner account metrics to track performance
- Deactivate unused distribution schemes to maintain clean state
- Test revenue processing with small amounts first 

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.