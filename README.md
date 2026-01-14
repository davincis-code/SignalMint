# SignalMint

Creator economy protocol for minting synthetic tokens that track influencer platforms, content monetization metrics, and creator fund growth on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

SignalMint is a decentralized protocol built on Stacks using the Clarity smart contract language. It enables content creators to tokenize their online presence by minting synthetic tokens that represent their platform performance, engagement metrics, and monetization success. Investors and supporters can hold these creator tokens, creating a direct economic relationship between creators and their communities.

## Features

### Creator Management
- **Creator Registration**: Content creators can register with their name and platform (YouTube, TikTok, Instagram, etc.)
- **Profile Tracking**: Maintains creator profiles with activity status, total tokens minted, and fund balances
- **Status Control**: Contract owner can activate/deactivate creator accounts

### Synthetic Token System
- **Creator Tokens**: Each registered creator can initialize their own synthetic token with custom pricing and initial supply
- **Performance-Based Scoring**: Tokens feature a performance score (0-100.00) calculated from platform metrics
- **Dynamic Pricing**: Creators can update token prices based on performance
- **Market Cap Tracking**: Automatic market cap calculation based on price and supply

### Platform Metrics Integration
- **Follower Tracking**: Monitor follower counts across platforms
- **Engagement Rate**: Track engagement metrics in basis points
- **Content Metrics**: Monitor total content published
- **Revenue Tracking**: Monthly revenue integration for monetization tracking

### Fund Management
- **Creator Funds**: Creators can maintain on-chain fund balances
- **Deposits and Withdrawals**: Full control over fund management
- **Platform Fees**: Configurable platform fee structure (default 2.5%)

### Token Operations
- **Minting**: Creators can mint new tokens up to the maximum supply
- **Transfers**: Standard token transfer functionality between addresses
- **Balance Queries**: Check token holdings for any holder-creator pair

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Minimum Token Price | 1,000 micro-tokens |
| Maximum Supply | 1,000,000,000,000 micro-tokens (1 trillion) |
| Default Platform Fee | 2.5% (250 basis points) |
| Maximum Platform Fee | 10% (1,000 basis points) |
| Performance Score Range | 0-10,000 (0.00-100.00) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Creator or token not found |
| u102 | err-already-exists | Creator or token already registered |
| u103 | err-insufficient-balance | Insufficient token or fund balance |
| u104 | err-invalid-amount | Invalid amount specified |
| u105 | err-unauthorized | Unauthorized action |
| u106 | err-token-not-active | Creator token is not active |
| u107 | err-invalid-price | Price below minimum threshold |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) - For deployment and interaction
- Node.js v16+ (for testing frameworks)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/SignalMint.git
cd SignalMint
```

2. Install Clarinet (if not installed):
```bash
# macOS
brew install clarinet

# Linux/Windows
# Download from https://github.com/hirosystems/clarinet/releases
```

3. Verify the contract:
```bash
cd SignalMint_contract
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Creator

```clarity
;; Register with your creator name and platform
(contract-call? .SignalMint register-creator "CryptoCreator" "YouTube")
```

### Initialize Creator Token

```clarity
;; Initialize token with price of 10,000 micro-tokens and 1,000,000 initial supply
(contract-call? .SignalMint initialize-creator-token u10000 u1000000)
```

### Update Platform Metrics

```clarity
;; Update metrics: 100k followers, 5% engagement, 500 posts, 10,000 monthly revenue
(contract-call? .SignalMint update-metrics u100000 u500 u500 u10000)
```

### Mint Additional Tokens

```clarity
;; Mint 50,000 new tokens
(contract-call? .SignalMint mint-tokens u50000)
```

### Transfer Tokens

```clarity
;; Transfer 1,000 tokens to another address
(contract-call? .SignalMint transfer-tokens 'ST1CREATOR... 'ST1RECIPIENT... u1000)
```

### Query Token Balance

```clarity
;; Get token balance for a holder
(contract-call? .SignalMint get-token-balance 'ST1HOLDER... 'ST1CREATOR...)
```

### Manage Creator Fund

```clarity
;; Add funds
(contract-call? .SignalMint add-to-creator-fund u50000)

;; Withdraw funds
(contract-call? .SignalMint withdraw-from-fund u25000)
```

## Contract Functions

### Public Functions

#### Creator Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-creator` | `name: string-ascii(50), platform: string-ascii(30)` | Register a new creator profile |
| `set-creator-status` | `creator: principal, active: bool` | Toggle creator status (owner only) |

#### Token Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `initialize-creator-token` | `initial-price: uint, initial-supply: uint` | Initialize creator's synthetic token |
| `mint-tokens` | `amount: uint` | Mint new tokens for the creator |
| `transfer-tokens` | `creator: principal, recipient: principal, amount: uint` | Transfer creator tokens between addresses |
| `update-token-price` | `new-price: uint` | Update the token price |

#### Metrics and Performance

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-metrics` | `followers: uint, engagement-rate: uint, content-count: uint, monthly-revenue: uint` | Update platform metrics and recalculate performance score |

#### Fund Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-to-creator-fund` | `amount: uint` | Deposit funds to creator account |
| `withdraw-from-fund` | `amount: uint` | Withdraw funds from creator account |

#### Administrative

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-platform-fee` | `new-fee: uint` | Update platform fee percentage (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-creator-info` | `creator: principal` | Creator profile data |
| `get-creator-token-info` | `creator: principal` | Token information |
| `get-token-balance` | `holder: principal, creator: principal` | Token balance for holder |
| `get-platform-metrics` | `creator: principal` | Platform metrics data |
| `get-total-creators` | none | Total registered creators |
| `get-platform-fee` | none | Current platform fee |
| `get-contract-owner` | none | Contract owner address |
| `calculate-market-cap` | `creator: principal` | Calculated market cap |

## Deployment Guide

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your-testnet-mnemonic"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet deployment settings
3. Deploy with appropriate STX for fees:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

1. Verify contract deployment:
```bash
stacks-cli get-contract-source <deployer-address> SignalMint
```

2. Test read-only functions:
```bash
stacks-cli call-read <deployer-address> SignalMint get-total-creators
```

## Security Notes

### Access Control
- **Owner Functions**: `set-creator-status` and `update-platform-fee` are restricted to the contract owner
- **Creator Functions**: Token minting, price updates, and metric updates are restricted to registered creators
- **Transfer Validation**: Token transfers validate sufficient balance before execution

### Input Validation
- Minimum token price enforcement (1,000 micro-tokens)
- Maximum supply cap (1 trillion micro-tokens)
- Maximum platform fee cap (10%)
- Non-zero amount validation on all transactions

### Known Considerations
- **Oracle Dependency**: Platform metrics are self-reported by creators; consider integrating trusted oracles for production
- **Price Manipulation**: Token prices are creator-controlled; implement governance mechanisms for price change limits
- **Performance Score**: The scoring algorithm uses weighted averages that may need adjustment based on platform-specific factors

### Best Practices
- Always verify transaction parameters before signing
- Monitor creator activity status before purchasing tokens
- Review performance scores and metrics for accuracy
- Keep private keys secure and never share mnemonics

### Audit Status
- This contract should undergo a professional security audit before mainnet deployment with significant value

## Data Structures

### Creator Profile
```clarity
{
  name: string-ascii(50),
  platform: string-ascii(30),
  is-active: bool,
  total-minted: uint,
  fund-balance: uint,
  created-at: uint
}
```

### Creator Token
```clarity
{
  token-price: uint,
  total-supply: uint,
  market-cap: uint,
  performance-score: uint,
  last-updated: uint
}
```

### Platform Metrics
```clarity
{
  followers: uint,
  engagement-rate: uint,
  content-count: uint,
  monthly-revenue: uint
}
```

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions and support, please open an issue on the GitHub repository.
