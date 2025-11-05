# Home Office Ergonomics Illusionist

A revolutionary blockchain-based system that optimizes posture and workplace ergonomics through smart contract automation on the Stacks blockchain.

## Overview

The Home Office Ergonomics Illusionist project leverages Clarity smart contracts to create a decentralized ergonomics management system. This platform provides automated posture monitoring, workspace adjustment recommendations, and standing desk usage analytics to improve remote work health outcomes.

## Features

### Core Functionality
- **Automated Chair Adjustment Tracking**: Records and randomizes lumbar support settings to build ergonomic resilience
- **Standing Desk Usage Analytics**: Monitors the latency between standing intentions and actual standing behavior
- **Posture Optimization**: Provides detailed ergonomic diagrams and recommendations
- **Blockchain-Verified Health Data**: Immutable records of workspace adjustment history

## Smart Contracts

### 1. Chair Adjustment Randomizer (`chair-adjustment-randomizer.clar`)
Manages lumbar support settings and chair adjustment configurations with randomized parameters to foster adaptive ergonomic resilience.

**Key Functions:**
- Register new chair configurations
- Apply randomized adjustment settings
- Track adjustment history
- Query user-specific chair data

### 2. Standing Desk Latency Monitor (`standing-desk-latency-monitor.clar`)
Tracks and analyzes the temporal gap between standing desk intentions and actual usage, providing behavioral insights for improved health outcomes.

**Key Functions:**
- Record standing intentions
- Log actual standing events
- Calculate latency metrics
- Generate usage statistics

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Home-Office-Ergonomics-Illusionist

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Contract Architecture

### Data Models
- **Chair Profiles**: User-specific ergonomic settings
- **Adjustment Events**: Timestamped configuration changes
- **Standing Sessions**: Intention and execution timestamps
- **Latency Metrics**: Calculated behavioral data

### Security Features
- Principal-based access control
- Input validation and error handling
- Immutable audit trails
- Prevention of unauthorized modifications

## Usage Examples

### Registering a Chair Configuration
```clarity
(contract-call? .chair-adjustment-randomizer register-chair u180 u45 u50)
```

### Recording Standing Intention
```clarity
(contract-call? .standing-desk-latency-monitor record-intention)
```

### Querying Latency Statistics
```clarity
(contract-call? .standing-desk-latency-monitor get-user-stats tx-sender)
```

## Development

### Running Tests
```bash
clarinet test
```

### Checking Contract Validity
```bash
clarinet check
```

### Local Development Network
```bash
clarinet integrate
```

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

---

**Built with Clarity on Stacks** 🔗
