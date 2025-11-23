# ShipFlow

A decentralized shipping logistics tracking system built on the Stacks blockchain. ShipFlow provides real-time, on-chain tracking and transparency for shipping logistics by tokenizing consignment data as non-fungible tokens (NFTs).

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Error Codes](#error-codes)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

ShipFlow transforms traditional shipping logistics by bringing consignment tracking on-chain. Each shipment is represented as a unique NFT, providing immutable proof of ownership and a complete, tamper-proof history of status updates throughout the delivery lifecycle.

### Key Benefits

- **Immutable Records**: All consignment data and status updates are permanently recorded on the blockchain
- **Transparent Tracking**: Anyone can verify the current status and complete history of a shipment
- **Ownership Transfer**: NFT-based ownership allows secure transfer of consignment rights
- **Decentralized Authorization**: Carrier management through smart contract permissions

## Features

### Consignment Management
- Create new consignments with detailed shipping information
- Tokenize each consignment as a unique NFT
- Transfer consignment ownership between parties
- Track origin, destination, weight, and descriptions

### Status Tracking
- Six predefined status states: Created, Picked Up, In Transit, Out for Delivery, Delivered, Cancelled
- Complete status history with timestamps, locations, and notes
- Block height-based timestamps for accurate tracking
- Immutable audit trail of all status changes

### Carrier Authorization
- Contract owner can authorize and revoke carrier permissions
- Only authorized parties can update consignment status
- Role-based access control for security

### Read-Only Queries
- Retrieve full consignment details
- Query current status and status history
- Check carrier authorization status
- Get total consignment count
- Resolve status codes to human-readable names

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Epoch | Latest |
| Token Standard | NFT (Non-Fungible Token) |
| Contract Name | ShipFlow |

### Data Limits

- Origin: 100 ASCII characters
- Destination: 100 ASCII characters
- Description: 200 ASCII characters
- Location: 100 ASCII characters
- Notes: 200 ASCII characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)
- Node.js and npm (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/shipflow.git
cd shipflow
```

2. Navigate to the contract directory:
```bash
cd ShipFlow_contract
```

3. Install dependencies and verify setup:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

5. Launch the local console for interactive testing:
```bash
clarinet console
```

## Usage Examples

### Creating a Consignment

```clarity
(contract-call? .ShipFlow create-consignment
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; carrier
    "New York, NY"                                ;; origin
    "Los Angeles, CA"                             ;; destination
    "Electronics - Fragile"                       ;; description
    u500                                          ;; weight in units
)
;; Returns: (ok u1) - the consignment ID
```

### Updating Consignment Status

```clarity
;; As the authorized carrier, update status to "In Transit"
(contract-call? .ShipFlow update-status
    u1                          ;; consignment-id
    u2                          ;; new-status (IN-TRANSIT)
    "Chicago, IL"               ;; current location
    "Package at sorting facility"  ;; notes
)
;; Returns: (ok true)
```

### Querying Consignment Details

```clarity
;; Get full consignment details
(contract-call? .ShipFlow get-consignment u1)
;; Returns consignment data tuple

;; Get current status
(contract-call? .ShipFlow get-status u1)
;; Returns: (ok u2)

;; Get human-readable status name
(contract-call? .ShipFlow get-status-name u2)
;; Returns: (ok "In Transit")

;; Get status history entry
(contract-call? .ShipFlow get-status-history-entry u1 u0)
;; Returns the first status update record
```

### Transferring Consignment Ownership

```clarity
;; Transfer consignment to a new owner
(contract-call? .ShipFlow transfer-consignment
    u1                                            ;; consignment-id
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE   ;; new-recipient
)
;; Returns: (ok true)
```

### Managing Carriers (Contract Owner Only)

```clarity
;; Authorize a new carrier
(contract-call? .ShipFlow authorize-carrier
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
;; Returns: (ok true)

;; Revoke carrier authorization
(contract-call? .ShipFlow revoke-carrier
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
;; Returns: (ok true)

;; Check if carrier is authorized
(contract-call? .ShipFlow is-carrier-authorized
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
;; Returns: true or false
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-consignment` | recipient, carrier, origin, destination, description, weight | Creates a new consignment and mints an NFT |
| `update-status` | consignment-id, new-status, location, notes | Updates the status of a consignment (carrier/owner only) |
| `transfer-consignment` | consignment-id, new-recipient | Transfers consignment ownership to a new recipient |
| `authorize-carrier` | carrier | Authorizes a carrier to update statuses (contract owner only) |
| `revoke-carrier` | carrier | Revokes carrier authorization (contract owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-consignment` | consignment-id | Full consignment data tuple or none |
| `get-status` | consignment-id | Current status code or error |
| `get-status-history-entry` | consignment-id, update-index | Status history entry or none |
| `get-status-update-count` | consignment-id | Number of status updates |
| `is-carrier-authorized` | carrier | Boolean authorization status |
| `get-total-consignments` | none | Total number of consignments created |
| `get-consignment-owner` | consignment-id | NFT owner principal or none |
| `get-status-name` | status-code | Human-readable status name or error |

## Data Structures

### Consignment Data

```clarity
{
    sender: principal,           ;; Original sender
    recipient: principal,        ;; Intended recipient
    carrier: principal,          ;; Assigned carrier
    origin: (string-ascii 100),  ;; Origin location
    destination: (string-ascii 100),  ;; Destination location
    description: (string-ascii 200),  ;; Package description
    weight: uint,                ;; Weight in units
    created-at: uint,            ;; Block height at creation
    status: uint,                ;; Current status code
    last-updated: uint           ;; Block height of last update
}
```

### Status History Entry

```clarity
{
    status: uint,                ;; Status code
    location: (string-ascii 100),  ;; Location at update
    timestamp: uint,             ;; Block height
    updated-by: principal,       ;; Who made the update
    notes: (string-ascii 200)    ;; Additional notes
}
```

### Status Codes

| Code | Constant | Description |
|------|----------|-------------|
| 0 | STATUS-CREATED | Consignment created |
| 1 | STATUS-PICKED-UP | Package picked up from sender |
| 2 | STATUS-IN-TRANSIT | Package in transit |
| 3 | STATUS-OUT-FOR-DELIVERY | Out for final delivery |
| 4 | STATUS-DELIVERED | Successfully delivered |
| 5 | STATUS-CANCELLED | Consignment cancelled |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Consignment not found |
| u102 | err-unauthorized | Caller not authorized for this operation |
| u103 | err-already-delivered | Cannot update status of delivered consignment |
| u104 | err-invalid-status | Invalid status code provided |
| u105 | err-already-exists | Consignment already exists |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet with testnet STX tokens

2. Update `Clarinet.toml` if needed:
```toml
[project]
name = 'ShipFlow_contract'

[contracts.ShipFlow]
path = 'contracts/ShipFlow.clar'
clarity_version = 3
epoch = 'latest'
```

3. Deploy using Clarinet:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

Or deploy directly via Stacks CLI:
```bash
stx deploy_contract ShipFlow.clar ShipFlow 0 <private-key> --testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet first

2. Audit the contract code

3. Deploy with sufficient STX for transaction fees:
```bash
stx deploy_contract ShipFlow.clar ShipFlow 0 <private-key> --mainnet
```

### Post-Deployment

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co)

2. Authorize initial carriers:
```clarity
(contract-call? '<deployer>.ShipFlow authorize-carrier '<carrier-principal>)
```

3. Document the contract address for frontend integration

## Security Considerations

### Access Control

- **Contract Owner**: The deployer address becomes the permanent contract owner with exclusive rights to authorize/revoke carriers
- **Carrier Authorization**: Only the contract owner can manage carrier permissions
- **Status Updates**: Only assigned carriers or the contract owner can update consignment status
- **Ownership Transfer**: Only the current consignment owner can transfer ownership

### Important Notes

1. **Immutability**: Once deployed, the contract owner cannot be changed. Ensure the deployment wallet is secure and accessible.

2. **Status Finality**: Once a consignment reaches "Delivered" status, no further updates are allowed to prevent tampering.

3. **NFT Ownership**: The consignment NFT represents ownership rights. Losing access to the owning wallet means losing control of the consignment.

4. **Data Permanence**: All data written to the blockchain is permanent. Ensure sensitive information is not stored directly on-chain.

5. **Carrier Trust**: Authorized carriers can update any consignment they are assigned to. Vet carriers carefully before authorization.

### Recommendations

- Use multi-signature wallets for contract owner operations in production
- Implement off-chain verification for carrier identity
- Consider implementing time-locks for sensitive operations
- Regularly audit authorized carriers list
- Store sensitive shipment details off-chain with only hashes on-chain

## Testing

Run the test suite:
```bash
cd ShipFlow_contract
clarinet test
```

For interactive testing:
```bash
clarinet console
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests to ensure functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please open an issue in the GitHub repository.
