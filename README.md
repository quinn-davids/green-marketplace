# Green Marketplace

A decentralized peer-to-peer carbon credit trading marketplace built on the Stacks blockchain using Clarity smart contracts. Green Marketplace enables transparent, secure trading of carbon credits with built-in discovery mechanisms, seller profiles, and transaction history.

## Overview

Green Marketplace provides a complete solution for carbon credit trading, allowing users to mint, list, purchase, and transfer carbon credits in a trustless environment. The platform includes seller rating systems, detailed listing information (certification type, vintage year), and automated escrow functionality to ensure secure transactions.

## Features

- **Carbon Credit Management**: Mint, transfer, and track carbon credit balances
- **Marketplace Listings**: Create and manage listings with detailed certification information
- **Secure Trading**: Built-in escrow system holds credits during active listings
- **Seller Discovery**: Searchable seller profiles with names and statistics
- **Rating System**: Rate sellers on a 1-5 star scale to build trust
- **Transaction History**: Complete audit trail of all marketplace transactions
- **Platform Fees**: Configurable platform fee structure (default 2.5%)
- **Certification Tracking**: Store certification type and vintage year for each listing
- **Listing Management**: Cancel listings and retrieve escrowed credits

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: green-marketplace
- **Default Platform Fee**: 250 basis points (2.5%)

### Data Structures

#### Credit Balances
Tracks carbon credit balances for each principal address.

#### Listings
Stores marketplace listings with the following attributes:
- Seller address
- Amount of credits
- Price per credit (in microSTX)
- Active status
- Certification type (up to 50 characters)
- Vintage year

#### Seller Profiles
Maintains seller information for discovery:
- Name (up to 100 characters)
- Total sales volume
- Rating sum
- Rating count

#### Transaction History
Records all completed transactions with:
- Listing ID
- Buyer and seller addresses
- Amount traded
- Price per credit
- Block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (recommended for additional tooling)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-marketplace
```

2. Navigate to the contract directory:
```bash
cd green-marketplace_contract
```

3. Install dependencies (if applicable):
```bash
npm install
```

4. Run Clarinet console to interact with the contract locally:
```bash
clarinet console
```

## Usage Examples

### Minting Carbon Credits (Owner Only)

```clarity
(contract-call? .green-marketplace mint-credits 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### Creating a Listing

```clarity
(contract-call? .green-marketplace create-listing
    u100                      ;; amount
    u50000                    ;; price per credit (microSTX)
    "VCS-2015"               ;; certification type
    u2023)                   ;; vintage year
```

### Purchasing Carbon Credits

```clarity
(contract-call? .green-marketplace purchase-credits
    u0                       ;; listing-id
    u50)                     ;; amount to purchase
```

### Setting Up a Seller Profile

```clarity
(contract-call? .green-marketplace set-seller-profile "EcoProjects Inc")
```

### Rating a Seller

```clarity
(contract-call? .green-marketplace rate-seller
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u5)                      ;; rating (1-5)
```

### Transferring Credits

```clarity
(contract-call? .green-marketplace transfer-credits
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u25)                     ;; amount
```

### Canceling a Listing

```clarity
(contract-call? .green-marketplace cancel-listing u0)
```

### Querying Data

#### Check Credit Balance
```clarity
(contract-call? .green-marketplace get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Listing Details
```clarity
(contract-call? .green-marketplace get-listing u0)
```

#### Get Seller Profile
```clarity
(contract-call? .green-marketplace get-seller-profile 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Seller Rating
```clarity
(contract-call? .green-marketplace get-seller-rating 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Transaction Details
```clarity
(contract-call? .green-marketplace get-transaction u0)
```

#### Get Platform Statistics
```clarity
(contract-call? .green-marketplace get-listing-count)
(contract-call? .green-marketplace get-transaction-count)
(contract-call? .green-marketplace get-platform-fee)
```

## Contract Functions Documentation

### Public Functions

#### mint-credits
```clarity
(mint-credits (recipient principal) (amount uint))
```
Mints new carbon credits to a recipient address. Only callable by the contract owner.

**Parameters:**
- `recipient`: Principal address to receive the credits
- `amount`: Number of credits to mint

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u106`: Invalid amount (must be > 0)

---

#### create-listing
```clarity
(create-listing (amount uint) (price-per-credit uint) (certification-type (string-ascii 50)) (vintage-year uint))
```
Creates a new marketplace listing for selling carbon credits. Credits are held in escrow until sold or cancelled.

**Parameters:**
- `amount`: Number of credits to list
- `price-per-credit`: Price per credit in microSTX
- `certification-type`: Certification standard (e.g., "VCS-2015", "Gold Standard")
- `vintage-year`: Year the credits were generated

**Returns:** `(response uint uint)` - The new listing ID

**Errors:**
- `u106`: Invalid amount
- `u105`: Invalid price
- `u104`: Insufficient credits in balance

---

#### purchase-credits
```clarity
(purchase-credits (listing-id uint) (amount uint))
```
Purchases carbon credits from an active listing. Transfers STX to seller (minus platform fee) and credits to buyer.

**Parameters:**
- `listing-id`: ID of the listing to purchase from
- `amount`: Number of credits to purchase

**Returns:** `(response uint uint)` - The transaction ID

**Errors:**
- `u101`: Listing not found
- `u107`: Listing is inactive
- `u108`: Cannot purchase own listing
- `u106`: Invalid amount
- `u104`: Insufficient credits in listing

---

#### cancel-listing
```clarity
(cancel-listing (listing-id uint))
```
Cancels an active listing and returns escrowed credits to the seller.

**Parameters:**
- `listing-id`: ID of the listing to cancel

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Listing not found
- `u102`: Unauthorized (not the seller)
- `u107`: Listing already inactive

---

#### set-seller-profile
```clarity
(set-seller-profile (name (string-ascii 100)))
```
Creates or updates a seller profile for marketplace discovery.

**Parameters:**
- `name`: Display name for the seller

**Returns:** `(response bool uint)`

---

#### rate-seller
```clarity
(rate-seller (seller principal) (rating uint))
```
Submits a rating for a seller (1-5 stars).

**Parameters:**
- `seller`: Principal address of the seller to rate
- `rating`: Rating value (1-5)

**Returns:** `(response bool uint)`

**Errors:**
- `u109`: Invalid rating (must be 1-5)

---

#### transfer-credits
```clarity
(transfer-credits (recipient principal) (amount uint))
```
Directly transfers carbon credits to another address.

**Parameters:**
- `recipient`: Principal address to receive credits
- `amount`: Number of credits to transfer

**Returns:** `(response bool uint)`

**Errors:**
- `u106`: Invalid amount
- `u104`: Insufficient credits

---

#### set-platform-fee
```clarity
(set-platform-fee (new-fee uint))
```
Updates the platform fee percentage. Only callable by contract owner.

**Parameters:**
- `new-fee`: New fee in basis points (e.g., 250 = 2.5%)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u110`: Fee exceeds maximum (10%)

---

### Read-Only Functions

#### get-balance
```clarity
(get-balance (account principal))
```
Returns the carbon credit balance for an account.

---

#### get-listing
```clarity
(get-listing (listing-id uint))
```
Returns detailed information about a listing.

---

#### get-seller-profile
```clarity
(get-seller-profile (seller principal))
```
Returns the seller profile information.

---

#### get-transaction
```clarity
(get-transaction (transaction-id uint))
```
Returns details of a specific transaction.

---

#### get-listing-count
```clarity
(get-listing-count)
```
Returns the total number of listings created.

---

#### get-transaction-count
```clarity
(get-transaction-count)
```
Returns the total number of transactions completed.

---

#### get-platform-fee
```clarity
(get-platform-fee)
```
Returns the current platform fee percentage in basis points.

---

#### get-seller-rating
```clarity
(get-seller-rating (seller principal))
```
Calculates and returns the average rating for a seller (multiplied by 100).

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. The contract is automatically deployed in the console environment.

3. Test functions using the console:
```clarity
(contract-call? .green-marketplace mint-credits tx-sender u1000)
```

### Testnet Deployment

1. Configure your testnet settings in `green-marketplace_contract/settings/Testnet.toml`

2. Check the deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update mainnet settings in `green-marketplace_contract/settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Carefully review the deployment plan and costs.

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Important:** Ensure you have sufficient STX in your deployment wallet for contract deployment and transaction fees.

## Security Notes

### Access Control
- Only the contract owner can mint new carbon credits
- Only the contract owner can modify platform fees
- Sellers can only cancel their own listings
- Buyers cannot purchase their own listings

### Escrow Mechanism
- Credits are automatically deducted from seller balance when creating a listing
- Credits are held in escrow by the contract until purchase or cancellation
- This prevents double-spending and ensures credits are available for purchase

### Fee Structure
- Platform fee is capped at 10% (1000 basis points)
- Fee is automatically deducted during purchase transactions
- Fee is transferred directly to the contract owner

### Input Validation
- All amounts must be greater than zero
- Prices must be greater than zero
- Ratings must be between 1 and 5
- Purchase amounts cannot exceed listing amounts

### Potential Considerations

1. **Credit Issuance**: The current implementation allows only the contract owner to mint credits. Consider implementing a more decentralized verification system for real-world deployments.

2. **Rating System**: The rating system has no purchase verification. Consider restricting ratings to verified buyers.

3. **Price Oracle**: Prices are set manually by sellers. Consider integrating price oracles for market transparency.

4. **Listing Discovery**: Off-chain indexing solutions are recommended for efficient marketplace browsing and filtering.

5. **Certification Verification**: The contract stores certification types as strings but doesn't verify them. Implement off-chain or oracle-based verification for production use.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Unauthorized to perform action |
| u103 | err-already-exists | Resource already exists |
| u104 | err-insufficient-credits | Insufficient credit balance |
| u105 | err-invalid-price | Price must be greater than zero |
| u106 | err-invalid-amount | Amount must be greater than zero |
| u107 | err-listing-inactive | Listing is not active |
| u108 | err-self-purchase | Cannot purchase own listing |
| u109 | - | Invalid rating (must be 1-5) |
| u110 | - | Fee exceeds maximum allowed |

## License

This project is provided as-is for educational and commercial purposes. Please review and ensure compliance with relevant carbon credit regulations in your jurisdiction before deployment.

## Contributing

Contributions are welcome! Please ensure all changes include appropriate tests and documentation.

## Support

For questions, issues, or contributions, please open an issue in the project repository.
