# ArtistVault 🎭

**NFT Royalty Management & Payment Distribution System on Stacks**

ArtistVault is a decentralized protocol that empowers NFT creators to manage earnings, track payments, and automate revenue distribution for collaborative projects. Built with Clarity on the Stacks blockchain, it provides transparent, on-chain payment processing with comprehensive analytics.

## Features

### 🎯 Core Capabilities
- **Automated Earnings Distribution** - Configure earnings rates (up to 50%) for your NFT collections
- **Creator Accounts** - Track lifetime earnings, transaction history, and account status on-chain
- **Team Distribution Management** - Multi-beneficiary revenue sharing for collaborative projects
- **Payment Ledger** - Complete immutable record of all payments and earnings distributions
- **Protocol Fee Control** - Transparent, adjustable protocol fees (default 2.5%)

### 📊 Analytics & Insights
- Real-time earnings tracking per creator
- Total sales volume per collection
- Historical payment records with block numbers
- Distribution payment verification and transparency

### 🔒 Security Features
- Creator-controlled earnings configurations
- Rate validation (prevents invalid distributions and over-allocations)
- On-chain verification of all payments
- Immutable payment history

## Smart Contract Overview

### Key Functions

#### For Creators
```clarity
;; Create a creator account
(create-creator-account)

;; Setup earnings rate for your NFT collection
(setup-collection-earnings (nft-contract principal) (earnings-rate uint))

;; Setup team distribution for collaborative projects
(setup-earnings-distribution (nft-contract principal) (beneficiaries (list 10 principal)) (allocations (list 10 uint)))
```

#### For Marketplaces
```clarity
;; Execute payment and distribute earnings automatically
(execute-payment (nft-contract principal) (payment-amount uint) (to-address principal))

;; Execute payment with team distribution
(execute-distributed-payment (nft-contract principal) (distribution-id uint) (payment-amount uint) (to-address principal))
```

#### Read-Only Functions
```clarity
;; Get creator account information
(get-creator-account (creator principal))

;; Get collection earnings configuration
(get-collection-earnings-config (nft-contract principal))

;; Get distribution configuration
(get-distribution-config (nft-contract principal) (distribution-id uint))

;; Calculate earnings amount
(calculate-earnings (payment-amount uint) (earnings-rate uint))
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet interactions
- Node.js 16+ (optional, for frontend development)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/AmychyFA/artistvault.git
cd artistvault
```

2. **Install Clarinet**
```bash
# macOS
brew install clarinet

# Linux/WSL
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz -o clarinet.tar.gz
tar -xzf clarinet.tar.gz
```

3. **Initialize the project**
```bash
clarinet integrate
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Deployment

#### Testnet
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

#### Mainnet
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## Usage Examples

### Example 1: Basic Earnings Setup

```clarity
;; Creator creates an account
(contract-call? .artistvault create-creator-account)

;; Configure 15% earnings for NFT collection
(contract-call? .artistvault setup-collection-earnings 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection 
    u1500) ;; 1500 basis points = 15%
```

### Example 2: Team Distribution Configuration

```clarity
;; Create a 4-way distribution: 40% / 30% / 20% / 10%
(contract-call? .artistvault setup-earnings-distribution 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.team-project
    (list 'ST1... 'ST2... 'ST3... 'ST4...)
    (list u4000 u3000 u2000 u1000))
```

### Example 3: Processing a Payment

```clarity
;; Marketplace processes payment and distributes earnings
(contract-call? .artistvault execute-payment 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection
    u2000000 ;; Payment amount in microSTX (2 STX)
    'ST2...) ;; Recipient address
```

### Example 4: Processing with Team Distribution

```clarity
;; Process payment with team distribution
(contract-call? .artistvault execute-distributed-payment 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.team-project
    u0 ;; Distribution ID
    u10000000 ;; Payment amount (10 STX)
    'ST2...) ;; Recipient address
```

## Data Structures

### Creator Account
```clarity
{
    lifetime-earnings: uint,    ;; Total earnings received (microSTX)
    transaction-count: uint,    ;; Number of payments processed
    account-active: bool        ;; Account status
}
```

### Collection Earnings Configuration
```clarity
{
    creator: principal,              ;; Creator's address
    earnings-rate: uint,             ;; In basis points (10000 = 100%)
    total-sales-volume: uint,        ;; Total payment volume
    total-earnings-paid: uint        ;; Total earnings distributed
}
```

### Earnings Distribution Configuration
```clarity
{
    beneficiaries: (list 10 principal),  ;; Up to 10 beneficiaries
    allocations: (list 10 uint),         ;; Corresponding allocations in basis points
    distribution-active: bool            ;; Distribution status
}
```

### Payment Record
```clarity
{
    from-address: principal,    ;; Sender's address
    to-address: principal,      ;; Recipient's address
    payment-amount: uint,       ;; Total payment amount
    earnings-amount: uint,      ;; Earnings distributed
    block-number: uint          ;; Block number of payment
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-admin-only` | Action requires protocol admin |
| u101 | `err-resource-not-found` | Resource not found |
| u102 | `err-access-denied` | Unauthorized access |
| u103 | `err-invalid-rate` | Invalid rate or amount value |
| u104 | `err-duplicate-entry` | Resource already exists |
| u105 | `err-invalid-distribution` | Invalid distribution configuration |
| u106 | `err-balance-insufficient` | Insufficient balance for operation |

## Architecture

ArtistVault uses a modular architecture with clear separation of concerns:

- **Account Management**: Creator registration and profile tracking
- **Earnings Configuration**: Per-collection earnings settings
- **Distribution Management**: Multi-party revenue distribution
- **Payment Processing**: Automated earnings distribution
- **Ledger Tracking**: Immutable payment records

## Roadmap

- [ ] Support for SIP-009 and SIP-010 token standards
- [ ] Advanced analytics dashboard with charts
- [ ] Multi-currency support (BTC, custom tokens)
- [ ] Automated escrow for disputed payments
- [ ] Batch payment processing for gas optimization
- [ ] Dynamic earnings rates based on conditions
- [ ] Integration with major Stacks NFT marketplaces
- [ ] DAO governance for protocol upgrades

## Contributing

We welcome contributions from the community! 

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -m 'Add new feature'`)
4. Push to the branch (`git push origin feature/new-feature`)
5. Open a Pull Request