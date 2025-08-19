# Decentralized Agricultural Seeds Trading Platform

A comprehensive peer-to-peer marketplace smart contract for agricultural seed trading built on the Stacks blockchain. This platform enables secure transactions between seed vendors and buyers with built-in quality assurance, reputation management, dispute resolution, and escrow-based payments.

## Overview

The Agricultural Seeds Trading Platform is a decentralized marketplace that connects seed vendors with agricultural buyers. The platform ensures transaction security through escrow payments, maintains vendor accountability through staking mechanisms, and provides dispute resolution services for problematic transactions.

## Core Features

### Vendor Management
- **Vendor Registration**: Seed vendors must stake a minimum amount (1 STX) to register
- **Reputation System**: Tracks completed transactions, ratings, and overall performance
- **Security Deposits**: Vendors maintain stakes to ensure accountability
- **Profile Management**: Comprehensive vendor profiles with transaction history

### Seed Listing Management
- **Product Listings**: Detailed seed information including species, variety, and specifications
- **Inventory Tracking**: Real-time quantity management and availability
- **Quality Metrics**: Germination percentage and harvest time specifications
- **Organic Certification**: Support for organic certification status
- **Expiration Management**: Time-limited listings with automatic expiration

### Order Processing
- **Secure Purchasing**: Escrow-based payment system for buyer protection
- **Order Tracking**: Complete transaction lifecycle management
- **Shipment Confirmation**: Vendor-initiated shipping notifications
- **Delivery Confirmation**: Customer-confirmed delivery process

### Rating and Review System
- **Transaction Feedback**: Comprehensive rating system (1-5 stars)
- **Written Reviews**: Detailed customer and vendor feedback
- **Reputation Calculation**: Weighted average ratings for vendor profiles
- **Review Integrity**: One review per transaction participant

### Dispute Resolution
- **Dispute Initiation**: Either party can raise transaction disputes
- **Evidence Support**: Comprehensive dispute documentation
- **Administrative Resolution**: Platform moderator intervention
- **Automated Refunds**: Smart contract-based resolution execution

## Smart Contract Architecture

### Data Structures

#### Agricultural Seed Listings
```clarity
{
    seed-vendor: principal,
    crop-species: (string-ascii 50),
    seed-variety: (string-ascii 50),
    product-description: (string-ascii 500),
    unit-price: uint,
    quantity-available: uint,
    germination-percentage: uint,
    days-to-harvest: uint,
    organic-certification-status: bool,
    listing-created-at: uint,
    listing-expires-at: uint,
    current-status: uint
}
```

#### Purchase Orders
```clarity
{
    associated-listing-id: uint,
    purchasing-customer: principal,
    selling-vendor: principal,
    ordered-quantity: uint,
    total-purchase-amount: uint,
    delivery-address: (string-ascii 200),
    order-created-at: uint,
    shipment-dispatched-at: (optional uint),
    package-delivered-at: (optional uint),
    transaction-status: uint
}
```

#### Vendor Reputation Profiles
```clarity
{
    completed-transactions: uint,
    received-ratings-count: uint,
    weighted-average-rating: uint,
    staked-amount: uint,
    overall-reputation-score: uint,
    profile-created-at: uint
}
```

### Transaction Status Constants
- `order-status-pending` (0): Initial listing state
- `order-status-confirmed` (1): Order placed and confirmed
- `order-status-in-transit` (2): Package shipped by vendor
- `order-status-delivered` (3): Package received by customer
- `order-status-completed` (4): Transaction fully completed
- `order-status-under-dispute` (5): Transaction under dispute
- `order-status-cancelled` (6): Transaction cancelled

## Key Functions

### Vendor Registration
```clarity
(register-as-seed-vendor (security-deposit uint))
```
Registers a new vendor with required security stake.

### Listing Management
```clarity
(create-seed-listing crop-species seed-variety product-description unit-price quantity-available germination-percentage days-to-harvest organic-certification-status listing-duration-blocks)
```
Creates a new seed listing with comprehensive product information.

```clarity
(cancel-seed-listing listing-ref)
```
Cancels an active listing (vendor only).

### Purchase Process
```clarity
(purchase-agricultural-seeds listing-ref desired-quantity delivery-address)
```
Initiates a seed purchase with escrow payment.

```clarity
(confirm-shipment-dispatch order-ref)
```
Vendor confirms order shipment.

```clarity
(confirm-package-delivery order-ref)
```
Customer confirms successful delivery and releases escrow funds.

### Rating System
```clarity
(submit-transaction-rating order-ref star-rating written-review)
```
Submit ratings and reviews for completed transactions.

### Dispute Resolution
```clarity
(initiate-transaction-dispute order-ref complaint-reason supporting-evidence)
```
Initiate a dispute for problematic transactions.

```clarity
(resolve-marketplace-dispute dispute-ref resolution-outcome refund-to-customer)
```
Administrative dispute resolution (admin only).

### Stake Management
```clarity
(withdraw-security-stake withdrawal-amount)
```
Withdraw vendor security deposits while maintaining minimum requirements.

## Read-Only Functions

### Data Retrieval
- `fetch-listing-details`: Get comprehensive listing information
- `fetch-order-details`: Retrieve order transaction details
- `fetch-vendor-profile`: Access vendor reputation and profile data
- `fetch-transaction-rating`: Get specific transaction ratings
- `fetch-dispute-details`: Retrieve dispute case information
- `fetch-escrow-balance`: Check escrow fund status
- `fetch-vendor-stake`: View vendor security deposits

### Platform Information
- `get-current-commission-rate`: Current platform fee percentage
- `get-minimum-stake-requirement`: Minimum vendor stake requirement
- `calculate-platform-fee`: Calculate fees for transaction amounts

## Economic Model

### Platform Fees
- Default commission rate: 2.5% of transaction value
- Fees collected during successful transaction completion
- Administrative control over commission rate adjustments

### Security Deposits
- Minimum vendor stake: 1 STX
- Stakes ensure vendor accountability and commitment
- Partial withdrawals allowed while maintaining minimum requirements

### Escrow System
- Full payment held in escrow during transaction lifecycle
- Automatic release upon delivery confirmation
- Dispute-based fund distribution through administrative resolution

## Error Handling

The contract implements comprehensive error handling with specific error codes:

- `ERR-OWNER-ONLY-ACCESS` (100): Administrative function access denied
- `ERR-RESOURCE-NOT-FOUND` (101): Requested resource does not exist
- `ERR-INSUFFICIENT-BALANCE` (102): Insufficient funds for operation
- `ERR-UNAUTHORIZED-ACCESS` (103): User lacks permission for action
- `ERR-INVALID-AMOUNT-PROVIDED` (104): Invalid numerical input
- `ERR-RESOURCE-ALREADY-EXISTS` (105): Resource creation conflict
- `ERR-INVALID-STATUS-TRANSITION` (106): Invalid state change attempt
- `ERR-LISTING-EXPIRED` (107): Attempted action on expired listing
- `ERR-INVALID-RATING-VALUE` (108): Rating outside valid range
- `ERR-RATING-ALREADY-SUBMITTED` (109): Duplicate rating attempt
- `ERR-DISPUTE-ALREADY-EXISTS` (110): Duplicate dispute creation
- `ERR-INVALID-DISPUTE-RESOLUTION` (111): Invalid dispute resolution attempt
- `ERR-INVALID-INPUT-PROVIDED` (112): General input validation failure

## Security Features

### Input Validation
- Comprehensive string and numeric input validation
- Range checking for all numerical parameters
- Existence validation for referenced resources

### Access Control
- Vendor-only listing management functions
- Customer-only delivery confirmation
- Administrative-only dispute resolution
- Stake withdrawal restricted to stake owners

### Business Logic Protection
- Inventory tracking prevents overselling
- Expiration checking prevents stale transactions
- Status transition validation ensures proper workflow
- Duplicate prevention for ratings and disputes

## Usage Guidelines

### For Vendors
1. Register with minimum security deposit
2. Create detailed seed listings with accurate information
3. Maintain adequate inventory levels
4. Confirm shipments promptly
5. Respond to customer feedback professionally

### For Customers
1. Review vendor ratings and reputation before purchasing
2. Provide accurate delivery information
3. Confirm delivery promptly upon receipt
4. Submit honest ratings and reviews
5. Document issues thoroughly if disputes arise

### For Administrators
1. Monitor platform activity for suspicious behavior
2. Resolve disputes fairly and promptly
3. Adjust platform parameters as needed
4. Maintain platform security and integrity

## Deployment Considerations

### Prerequisites
- Stacks blockchain testnet or mainnet access
- Sufficient STX for contract deployment and initial operations
- Administrative account for platform management

### Configuration
- Set appropriate commission rates for platform sustainability
- Establish minimum stake requirements based on market conditions
- Configure dispute resolution procedures and policies

### Monitoring
- Track transaction volumes and success rates
- Monitor dispute frequency and resolution times
- Analyze vendor performance and customer satisfaction
- Review platform fee collection and distribution