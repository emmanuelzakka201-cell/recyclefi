## Blockchain Recycling Rewards System

RecycleFi is a decentralized incentive platform that rewards users for recycling materials. Built on Stacks blockchain using Clarity smart contracts, it creates a transparent and immutable record of recycling activities while providing token-based rewards.

## Overview

The RecycleFi platform allows:
- **Users** to earn rewards by submitting recycling activities
- **Recycling Centers** to verify and validate recycling submissions
- **Administrators** to manage the reward system and recycling center registration
- Transparent tracking of all recycling activities on the blockchain

## Core Features

### 1. Recycling Center Management
- Register authorized recycling centers
- Manage center status (active/inactive)
- Track verification statistics per center

### 2. Material Type Support
- Support for multiple recyclable materials (plastic, paper, glass, metal, electronics, organic)
- Configurable reward rates per material type
- Weight-based reward calculation

### 3. Recycling Submission & Verification
- Users submit recycling activities with material type and weight
- Recycling centers verify submissions
- Automatic reward distribution upon verification
- Rejection handling with reason tracking

### 4. Reward System
- Token-based rewards (RecycleTokens)
- Dynamic reward rates per material type
- Total supply tracking
- User balance management

### 5. Statistics & Tracking
- User-level recycling statistics
- Global recycling metrics
- Material-specific tracking
- Leaderboard capabilities

## Smart Contract Architecture

### Data Structures

**Recycling Centers**
- Principal address
- Name
- Active status
- Verification count

**Material Rewards**
- Material type identifier
- Tokens per kilogram

**Recycling Submissions**
- Unique submission ID
- User principal
- Material type
- Weight
- Verification status
- Verifying center
- Timestamps

**User Statistics**
- Total weight recycled
- Total rewards earned
- Number of verified submissions

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
cd recyclefi
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

### Deployment

Configure your deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml`, then deploy using Clarinet.

## Usage Examples

### 1. Register a Recycling Center (Admin)
```clarity
(contract-call? .recyclefi register-recycling-center tx-sender "EcoCenter Downtown")
```

### 2. Submit Recycling Activity (User)
```clarity
(contract-call? .recyclefi submit-recycling u1 u50) ;; material-type: plastic, weight: 50kg
```

### 3. Verify Submission (Recycling Center)
```clarity
(contract-call? .recyclefi verify-recycling u1) ;; submission-id: 1
```

### 4. Check User Balance
```clarity
(contract-call? .recyclefi get-user-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Material Types

1. **Plastic** - Bottles, containers, packaging
2. **Paper** - Cardboard, newspapers, office paper
3. **Glass** - Bottles, jars
4. **Metal** - Aluminum cans, steel containers
5. **Electronics** - E-waste, batteries
6. **Organic** - Compostable materials

## Security Features

- Role-based access control (admin, recycling centers, users)
- Input validation for all submissions
- Prevention of double verification
- Immutable audit trail
- Overflow protection on calculations

## Future Enhancements

- NFT badges for milestone achievements
- Tiered reward multipliers for consistent recyclers
- Material-specific challenges and bonuses
- Integration with IoT-enabled recycling bins
- Carbon credit tokenization

## Contributing

Contributions are welcome! Please ensure all tests pass and contracts check successfully before submitting pull requests.

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue on the project repository.
