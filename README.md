# Onchain Treasury

## Overview

Onchain Treasury is a decentralized treasury service built on the Stacks blockchain, enabling permissionless access and programmable workflows for treasury management. This system provides transparent, automated mechanisms for managing organizational funds through auction-based processes.

## Features

- **Permissionless Access**: Open participation in treasury operations without centralized gatekeepers
- **Auction Engine**: Sophisticated bidding and settlement mechanisms for treasury assets
- **Transparent Operations**: All treasury actions visible and verifiable on-chain
- **Automated Settlements**: Smart contract-based settlement logic eliminates manual intervention
- **Programmable Workflows**: Flexible rules for treasury management and distribution

## Architecture

### Contracts

#### treasury-auction
The auction engine contract handles all bidding and settlement operations for treasury assets. Key functionalities include:

- Create and manage auctions for treasury assets
- Process and track bids from participants
- Execute automated settlements when auctions conclude
- Manage auction parameters and timing
- Handle refunds and payouts

## Use Cases

1. **Asset Liquidation**: Sell treasury holdings through fair, transparent auctions
2. **Price Discovery**: Determine market value for treasury assets
3. **Fund Raising**: Generate capital through structured asset sales
4. **Budget Allocation**: Distribute treasury resources based on competitive bidding
5. **Decentralized Finance**: Enable DeFi protocols to manage treasuries programmatically

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites

- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/GallagherMullennex87/onchain-treasury.git

# Navigate to project directory
cd onchain-treasury

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
npm test
```

## Contract Interaction

### Creating an Auction

Interact with the `treasury-auction` contract to create new auctions:

```clarity
(contract-call? .treasury-auction create-auction ...)
```

### Placing Bids

Participants can place bids on active auctions:

```clarity
(contract-call? .treasury-auction place-bid ...)
```

## Security Considerations

- All auction logic is transparent and auditable
- Bids are immutable once placed
- Automated settlement prevents manipulation
- Time-locked auctions ensure fair participation
- No single point of control or failure

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions and support, please open an issue in the GitHub repository.
