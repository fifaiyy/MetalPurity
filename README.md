# MetalPurity

A comprehensive supply chain tracking smart contract for precious metal purity and origin certification built on the Stacks blockchain using Clarity.

## Overview

MetalPurity provides a decentralized solution for tracking precious metals throughout their supply chain journey. The contract enables tamper-proof certification of metal purity, origin verification, and transparent ownership transfers, ensuring trust and authenticity in precious metal transactions.

## Features

- **Metal Registration**: Register new precious metals with detailed information including type, weight, purity, origin, and mine location
- **Purity Certification**: Authorized certifiers can issue and manage purity certifications with cryptographic proof
- **Ownership Tracking**: Complete ownership history with transfer records and optional pricing information
- **Certifier Management**: Administrative control over authorized certification entities
- **Data Integrity**: Immutable records with block height timestamps for all transactions
- **Access Control**: Role-based permissions for different contract operations
- **Emergency Controls**: Contract owner can pause/unpause contract operations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Contract Size**: ~297 lines
- **Testing Framework**: Vitest with Clarinet SDK

### Data Structures

#### Metal Registry
Each metal piece is tracked with:
- Metal type (gold, silver, platinum, etc.)
- Weight in grams (with 3 decimal precision)
- Purity percentage (with 2 decimal precision, e.g., 9999 = 99.99%)
- Origin country/region
- Specific mine location
- Current owner
- Creation and last updated timestamps

#### Certifications
Multiple certifications per metal with:
- Certifying authority
- Certified purity level
- Certification timestamp
- Certificate document hash
- Validity status

#### Ownership History
Complete transfer history including:
- Previous and new owners
- Transfer timestamp
- Optional transaction price
- Transfer notes

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MetalPurity
```

2. Install dependencies:
```bash
cd MetalPurity_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Start local development:
```bash
clarinet console
```

## Usage Examples

### Register a New Metal Piece

```clarity
(contract-call? .MetalPurity register-metal
  "gold"
  u31103    ;; 31.103 grams (1 troy ounce)
  u9999     ;; 99.99% purity
  "South Africa"
  "Witwatersrand Basin")
```

### Add an Authorized Certifier

```clarity
(contract-call? .MetalPurity add-certifier
  'SP1HDYXXXXXXXXXXXXXXXXXXXXXXXXXXX
  "London Bullion Market Association")
```

### Issue a Purity Certification

```clarity
(contract-call? .MetalPurity certify-purity
  u1        ;; metal-id
  u9995     ;; certified purity (99.95%)
  0x1234567890abcdef...)  ;; certificate hash
```

### Transfer Ownership

```clarity
(contract-call? .MetalPurity transfer-ownership
  u1        ;; metal-id
  'SP2NEWOWNERXXXXXXXXXXXXXXXXXXXXX
  (some u1000000)  ;; price in microSTX
  "Sale to certified dealer")
```

## Contract Functions

### Public Functions

#### Administrative Functions
- `add-certifier(certifier, name)` - Add authorized certifier (owner only)
- `toggle-contract(enabled)` - Emergency pause/unpause (owner only)

#### Metal Management
- `register-metal(type, weight, purity, origin, mine-location)` - Register new metal
- `update-metal-info(metal-id, new-weight, new-purity)` - Update metal details (owner only)
- `transfer-ownership(metal-id, new-owner, price, notes)` - Transfer ownership

#### Certification Management
- `certify-purity(metal-id, purity-certified, certificate-hash)` - Issue certification
- `revoke-certification(metal-id, cert-id)` - Revoke certification

### Read-Only Functions

#### Data Retrieval
- `get-metal(metal-id)` - Get metal information
- `get-certification(metal-id, cert-id)` - Get certification details
- `get-certifier(certifier)` - Get certifier information
- `get-transfer(metal-id, transfer-id)` - Get transfer details

#### Counters and Status
- `get-certification-count(metal-id)` - Number of certifications
- `get-transfer-count(metal-id)` - Number of transfers
- `get-next-metal-id()` - Next available metal ID
- `get-total-metals()` - Total registered metals
- `is-authorized-certifier(certifier)` - Check certifier authorization
- `is-contract-enabled()` - Check if contract is active
- `metal-exists(metal-id)` - Check if metal exists

## Error Codes

- `u100` - ERR_UNAUTHORIZED: Insufficient permissions
- `u101` - ERR_NOT_FOUND: Requested resource not found
- `u102` - ERR_ALREADY_EXISTS: Resource already exists
- `u103` - ERR_INVALID_PURITY: Invalid purity value (must be 1-10000)
- `u104` - ERR_INVALID_WEIGHT: Invalid weight value (must be > 0)
- `u105` - ERR_INVALID_CERTIFIER: Certifier not authorized or inactive

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure sufficient STX balance for deployment
3. Deploy with production settings:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add initial authorized certifiers
2. Test registration and certification flows
3. Configure monitoring and alerting

## Security Considerations

### Access Control
- Contract owner has administrative privileges (add certifiers, emergency controls)
- Only metal owners can transfer ownership or update metal information
- Only authorized certifiers can issue purity certifications
- Certifiers can only revoke their own certifications (plus contract owner)

### Data Integrity
- All timestamps use block heights for immutability
- Purity values are validated within acceptable ranges (0-100%)
- Weight values must be positive
- Certificate hashes provide cryptographic proof of external documents

### Best Practices
- Regularly audit authorized certifiers
- Implement off-chain certificate verification systems
- Monitor for unusual ownership transfer patterns
- Maintain backup of certificate documents referenced by hashes

### Known Limitations
- No built-in function to list metals by owner (requires off-chain indexing)
- Certificate document storage is off-chain (only hashes stored)
- No automatic certification expiration (manual revocation required)

## Testing

The project includes comprehensive unit tests using Vitest and Clarinet SDK:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC License

## Support

For technical support or questions about the MetalPurity contract, please refer to the Stacks documentation or submit an issue in the project repository.