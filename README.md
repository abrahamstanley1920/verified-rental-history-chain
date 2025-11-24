# Verified Rental History Chain

A tamper-proof rental history ledger built on the Stacks blockchain that enables transparent and verifiable tracking of rental relationships between tenants and landlords.

## Overview

The Verified Rental History Chain provides a decentralized solution for recording and verifying rental payment history, landlord reviews, tenant scores, and dispute resolution. This system creates an immutable record that protects both tenants and landlords by ensuring all rental history data is verifiable and cannot be manipulated.

## Key Features

- **Payment Tracking**: Record and verify all rental payments with timestamps and amounts
- **Landlord Reviews**: Tenants can leave verified reviews of landlords based on actual rental relationships
- **Tenant Scores**: Build a reputation score based on payment history and landlord feedback
- **Dispute Management**: Handle disputes with verifiable proof stored on-chain
- **Eviction-Proof Records**: Rental history cannot be erased or manipulated by any party
- **Transparency**: All parties can verify rental history through blockchain records

## Use Cases

### For Tenants
- Build a verifiable rental payment history
- Prove good tenant behavior to future landlords
- Leave honest reviews of landlords
- Protect against false claims or manipulated records

### For Landlords
- Verify tenant payment history before accepting applications
- Record tenant behavior and payment reliability
- Respond to disputes with verifiable evidence
- Build reputation through tenant reviews

## Smart Contracts

- **rental-history-core**: Main contract handling payment logs, reviews, tenant scores, and dispute resolution

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd verified-rental-history-chain

# Install dependencies
npm install

# Run tests
npm test
```

### Contract Verification

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test
```

## Project Structure

```
verified-rental-history-chain/
├── contracts/          # Clarity smart contracts
├── tests/             # Contract test files
├── settings/          # Network configuration
├── Clarinet.toml      # Clarinet configuration
└── package.json       # Node.js dependencies
```

## Security Considerations

- All rental records are immutable once written to the blockchain
- Only authorized parties (tenant/landlord) can create records for their relationships
- Dispute resolution provides transparency while protecting participant privacy
- Payment records include cryptographic verification

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Disclaimer

This smart contract system is provided as-is for educational and development purposes. Users should perform their own security audits before deploying to mainnet or handling real value.
