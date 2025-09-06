# Truthdrop - Journalism NFT Fund

A decentralized platform for backing credible, verified reporters through NFT-based funding mechanisms.

## Overview

Truthdrop is a Clarity smart contract system that enables the creation and management of a journalism fund where supporters can back verified reporters through NFT purchases. The platform aims to support independent journalism by providing a transparent funding mechanism built on the Stacks blockchain.

## Core Features

- **Reporter Verification**: A system to verify and register credible reporters
- **NFT-Based Funding**: Supporters can purchase NFTs to fund specific reporters
- **Transparent Fund Management**: All funding activities are recorded on-chain
- **Reporter Profiles**: Verified reporters can create profiles and funding goals

## Smart Contracts

The system consists of two main smart contracts:

1. **Reporter Registry Contract** (`reporter-registry.clar`)
   - Manages reporter verification and registration
   - Handles reporter profiles and credentials
   - Tracks reporter funding goals and achievements

2. **Journalism Fund Contract** (`journalism-fund.clar`)
   - Manages NFT minting for funding campaigns
   - Handles fund distribution to reporters
   - Tracks funding statistics and metrics

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   npm install
   ```

### Development

1. Check contract syntax:
   ```bash
   clarinet check
   ```

2. Run tests:
   ```bash
   npm test
   ```

3. Deploy locally:
   ```bash
   clarinet integrate
   ```

## Project Structure

```
truthdrop/
├── contracts/               # Clarity smart contracts
│   ├── reporter-registry.clar
│   └── journalism-fund.clar
├── tests/                   # Contract tests
├── settings/                # Network configurations
├── Clarinet.toml           # Clarinet configuration
└── package.json            # Node.js dependencies
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions and support, please open an issue on the repository.
