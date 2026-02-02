A peer-to-peer foreign exchange platform built on the Stacks blockchain using Clarity smart contracts. ForexDAO enables users to create, discover, and execute currency swaps directly with other users without intermediaries.

## Overview

ForexDAO is a decentralized autonomous organization (DAO) that facilitates foreign exchange operations through smart contracts. The platform allows users to:

- Create currency swap offers with custom exchange rates
- Browse and accept existing swap offers
- Execute atomic swaps with escrow protection
- Vote on platform governance proposals
- Participate in DAO governance and fee distribution

## Features

### Core Functionality
- **Swap Creation**: Users can create offers to exchange one currency for another
- **Swap Discovery**: Browse available swap offers with filtering capabilities
- **Atomic Execution**: Secure, trustless swap execution with built-in escrow
- **Rate Management**: Dynamic exchange rate setting by offer creators
- **Expiration Handling**: Time-limited offers with automatic expiration

### Governance
- **DAO Voting**: Token-based voting on platform proposals
- **Fee Management**: Decentralized control over platform fees
- **Parameter Updates**: Community-driven updates to swap parameters

### Security
- **Escrow Protection**: Funds locked in smart contract until swap completion
- **Status Tracking**: Real-time swap status monitoring
- **Emergency Controls**: Admin functions for exceptional circumstances

## Smart Contract Architecture

The ForexDAO system consists of a single main contract (`forex-dao.clar`) that handles:

- Swap offer creation and management
- Order matching and execution
- Escrow and fund management
- Governance and voting mechanisms
- Fee collection and distribution

## Getting Started

### Prerequisites
- Clarinet CLI tool
- Node.js and npm
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd ForexDAO
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage

#### Creating a Swap Offer
```clarity
(contract-call? .forex-dao create-swap-offer u100 u105 "USD" "EUR" u1000)
```

#### Accepting a Swap Offer
```clarity
(contract-call? .forex-dao accept-swap-offer u1)
```

#### Executing a Swap
```clarity
(contract-call? .forex-dao execute-swap u1)
```

## Contract Details

### Data Structures

- **SwapOffer**: Contains swap parameters, amounts, currencies, and status
- **SwapExecution**: Tracks active swap executions and participants
- **GovernanceProposal**: Manages DAO voting and proposals

### Key Functions

- `create-swap-offer`: Create a new currency swap offer
- `accept-swap-offer`: Accept an existing swap offer
- `execute-swap`: Execute a matched swap with escrow
- `cancel-swap-offer`: Cancel an active swap offer
- `vote-on-proposal`: Participate in DAO governance

## Testing

The project includes comprehensive tests covering:
- Swap offer creation and management
- Order matching and execution
- Governance voting mechanisms
- Edge cases and error handling

Run tests with:
```bash
clarinet test
```

## Governance

ForexDAO operates as a decentralized autonomous organization where token holders can:

- Propose changes to swap fees
- Vote on platform updates
- Control emergency functions
- Distribute collected fees

## Security Considerations

- All swaps are executed atomically to prevent partial execution
- Funds are held in escrow until swap completion
- Emergency admin functions exist for exceptional circumstances
- Comprehensive input validation prevents common attacks

## Roadmap

- [ ] Multi-currency support expansion
- [ ] Advanced order matching algorithms
- [ ] Integration with external price oracles
- [ ] Mobile app interface
- [ ] Cross-chain swap capabilities

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Join our community Discord
- Check the documentation wiki

---

*ForexDAO - Democratizing Foreign Exchange Through Blockchain Technology*