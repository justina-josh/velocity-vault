# VelocityVault: Advanced Multi-Tier Liquidity Mining Protocol

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Clarity](https://img.shields.io/badge/Clarity-2.0-blue.svg)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Stacks-2.1-orange.svg)](https://www.stacks.co/)

## Overview

VelocityVault represents a paradigm shift in decentralized finance, engineered to maximize capital efficiency while preserving Bitcoin's foundational security principles. Built on Stacks Layer 2, this protocol introduces a sophisticated multi-tier architecture that rewards long-term commitment through exponential yield curves and governance participation.

### Key Features

- **🚀 Multi-Tier Staking System**: Progressive reward scaling based on commitment levels
- **⚡ Dynamic Yield Engine**: Time-weighted reward distribution with decay resistance  
- **🏛️ Quadratic Governance**: Stake-weighted voting preventing plutocratic control
- **🔒 Circuit Breaker Protocol**: Multi-layered emergency systems with automated safeguards
- **📊 Analytics Token Integration**: Native token for protocol metrics and governance
- **🛡️ Bitcoin-Secured Architecture**: Inheriting Bitcoin's immutable security guarantees

## Architecture

### Core Components

#### 1. Staking Engine

- **Flexible Lock Periods**: Liquid staking, 1-month, and 2-month commitments
- **Automatic Tier Progression**: Merit-based advancement through stake thresholds
- **Compound Reward Calculation**: Time-decay resistant yield optimization

#### 2. Tier System

| Tier | Minimum Stake | Reward Multiplier | Features |
|------|---------------|-------------------|----------|
| **Velocity** (Entry) | 1M uSTX | 1.0x | Basic staking |
| **Momentum** (Enhanced) | 5M uSTX | 1.5x | Enhanced governance, analytics |
| **Apex** (Maximum) | 10M uSTX | 2.0x | Full protocol access |

#### 3. Governance Framework

- **Proposal Creation**: Minimum 1M voting power threshold
- **Weighted Voting**: Stake-proportional influence with safeguards
- **Time-bounded Execution**: Configurable voting periods with automatic expiry

## Smart Contract Interface

### Public Functions

#### Staking Operations

```clarity
;; Stake STX tokens with optional lock commitment
(define-public (stake-stx (amount uint) (lock-period uint)))

;; Initiate withdrawal with cooldown period
(define-public (initiate-unstake (amount uint)))

;; Complete withdrawal after cooldown
(define-public (complete-unstake))
```

#### Governance Functions

```clarity
;; Create new governance proposal
(define-public (create-proposal (description (string-utf8 256)) (voting-period uint)))

;; Cast weighted vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool)))
```

#### Administrative Functions

```clarity
;; Emergency protocol pause (owner only)
(define-public (pause-contract))

;; Resume protocol operations (owner only)
(define-public (resume-contract))

;; Initialize tier configurations (owner only)
(define-public (initialize-contract))
```

### Read-Only Functions

```clarity
;; Get total value locked
(define-read-only (get-stx-pool))

;; Get governance proposal count
(define-read-only (get-proposal-count))

;; Get protocol owner
(define-read-only (get-contract-owner))
```

## Data Structures

### User Positions

Comprehensive tracking of user state including collateral, debt, voting power, and tier status.

```clarity
(define-map UserPositions principal {
  total-collateral: uint,
  total-debt: uint,
  health-factor: uint,
  last-updated: uint,
  stx-staked: uint,
  analytics-tokens: uint,
  voting-power: uint,
  tier-level: uint,
  rewards-multiplier: uint
})
```

### Staking Positions

Detailed staking records with time-based reward tracking.

```clarity
(define-map StakingPositions principal {
  amount: uint,
  start-block: uint,
  last-claim: uint,
  lock-period: uint,
  cooldown-start: (optional uint),
  accumulated-rewards: uint
})
```

### Governance Proposals

Democratic proposal management with weighted voting mechanisms.

```clarity
(define-map Proposals { proposal-id: uint } {
  creator: principal,
  description: (string-utf8 256),
  start-block: uint,
  end-block: uint,
  executed: bool,
  votes-for: uint,
  votes-against: uint,
  minimum-votes: uint
})
```

## Security Features

### Circuit Breaker System

- **Emergency Pause**: Immediate protocol suspension capability
- **Cooldown Periods**: Mandatory 24-hour withdrawal delays
- **Authorization Checks**: Multi-layer permission validation

### Economic Security

- **Minimum Stakes**: 1M uSTX entry barrier preventing spam
- **Lock Multipliers**: Commitment-based reward enhancement
- **Health Factors**: Risk assessment and position monitoring

## Economic Model

### Reward Calculation

```clarity
rewards = (stake_amount * base_rate * tier_multiplier * lock_multiplier * time_factor) / 14400000
```

### Parameters

- **Base APY**: 5% (configurable)
- **Tier Multipliers**: 1.0x, 1.5x, 2.0x
- **Lock Multipliers**: 1.0x (liquid), 1.25x (1-month), 1.5x (2-month)
- **Cooldown Period**: 1440 blocks (~24 hours)

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development toolkit
- [Node.js](https://nodejs.org/) - JavaScript runtime
- [Stacks Wallet](https://www.hiro.so/wallet) - For mainnet interactions

### Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/justina-josh/velocity-vault.git
   cd velocity-vault
   ```

2. **Install dependencies**

   ```bash
   npm install
   ```

3. **Initialize Clarinet project**

   ```bash
   clarinet check
   ```

### Testing

Run the comprehensive test suite:

```bash
npm test
```

Check contract syntax and analysis:

```bash
clarinet check
```

Format code according to standards:

```bash
clarinet fmt --in-place
```

### Deployment

#### Testnet Deployment

```bash
clarinet publish --testnet
```

#### Mainnet Deployment

```bash
clarinet publish --mainnet
```

## Usage Examples

### Basic Staking

```clarity
;; Stake 2M uSTX with no lock (liquid staking)
(contract-call? .velocity-vault stake-stx u2000000 u0)

;; Stake 5M uSTX with 1-month lock for enhanced rewards
(contract-call? .velocity-vault stake-stx u5000000 u4320)
```

### Governance Participation

```clarity
;; Create a proposal to adjust reward rates
(contract-call? .velocity-vault create-proposal 
  "Increase base reward rate to 6% APY" 
  u2880)

;; Vote in favor of proposal #1
(contract-call? .velocity-vault vote-on-proposal u1 true)
```

## API Integration

### Web3 Integration Example

```javascript
import { openContractCall } from '@stacks/connect';

const stakeSTX = async (amount, lockPeriod) => {
  await openContractCall({
    contractAddress: 'SP1...',  // Contract address
    contractName: 'velocity-vault',
    functionName: 'stake-stx',
    functionArgs: [
      uintCV(amount),
      uintCV(lockPeriod)
    ],
    network: new StacksTestnet()
  });
};
```

## Error Handling

The protocol uses a comprehensive error system:

| Error Code | Description | Resolution |
|------------|-------------|------------|
| `u1000` | Not authorized | Check permissions |
| `u1001` | Invalid protocol | Verify parameters |
| `u1002` | Invalid amount | Check stake amount |
| `u1003` | Insufficient STX | Verify balance |
| `u1004` | Cooldown active | Wait for cooldown |
| `u1005` | No stake found | Create staking position |
| `u1006` | Below minimum | Increase stake amount |
| `u1007` | Contract paused | Wait for resume |

## Development Roadmap

### Phase 1: Core Protocol ✅

- [x] Multi-tier staking system
- [x] Governance framework
- [x] Emergency controls
- [x] Reward calculation engine

### Phase 2: Advanced Features 🚧

- [ ] Cross-chain bridge integration
- [ ] Advanced analytics dashboard
- [ ] Automated compound strategies
- [ ] MEV protection mechanisms

### Phase 3: Enterprise Features 🔮

- [ ] Institutional custody integration
- [ ] Compliance reporting tools
- [ ] Advanced risk management
- [ ] Liquidity provision protocols

## Contributing

We welcome contributions to VelocityVault! Please read our [Contributing Guidelines](CONTRIBUTING.md) before submitting pull requests.

### Development Process

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request
5. Pass security review

### Code Standards

- Follow Clarity best practices
- Maintain 100% test coverage
- Document all public functions
- Use semantic versioning

## Security

### Audit Status

- **Internal Review**: ✅ Completed
- **External Audit**: 🔄 Scheduled Q4 2025
- **Bug Bounty**: 🔄 Launching soon

### Vulnerability Reporting

Please report security vulnerabilities to <security@velocityvault.fi>. We take all reports seriously and will respond within 24 hours.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
