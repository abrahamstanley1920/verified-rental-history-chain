# Rental History Ledger Implementation

## Overview

This PR implements a comprehensive rental history ledger smart contract that provides tamper-proof tracking of rental relationships, payment history, landlord reviews, tenant scores, and dispute resolution.

## Changes

### Smart Contract: `rental-history-core`

A 426-line Clarity smart contract implementing the core rental history system with the following features:

#### Key Features

1. **Rental Agreement Management**
   - Create rental agreements between landlords and tenants
   - Track property address, monthly rent, and rental duration
   - Active/inactive status tracking
   - End rental agreements

2. **Payment Tracking**
   - Log rental payments with timestamps and amounts
   - Landlord verification of payments
   - Payment history linked to rental agreements
   - Monthly payment tracking

3. **Tenant Scoring System**
   - Initial score of 500 out of 1000 for new tenants
   - Score increases by 10 for on-time/full payments
   - Score decreases by 10 for late/partial payments
   - Tracks total, on-time, and late payment counts
   - Tracks total number of rentals

4. **Landlord Review System**
   - Tenants can review landlords (1-5 star rating)
   - Include comments up to 500 characters
   - Reviews linked to verified rental relationships
   - Immutable once submitted

5. **Dispute Resolution**
   - Either party can file disputes with evidence
   - Evidence storage up to 1000 characters
   - Resolution tracking by contract owner
   - Immutable dispute records

#### Data Structures

- **Rentals**: Stores rental agreement details
- **Payments**: Records all payment transactions
- **Landlord Reviews**: Tenant feedback on landlords
- **Tenant Scores**: Reputation metrics for tenants
- **Disputes**: Conflict records with resolution status
- **Lookup Maps**: Efficient queries for counts and relationships

#### Public Functions

- `create-rental`: Establish new rental agreement
- `log-payment`: Record rental payment
- `verify-payment`: Landlord confirms payment
- `submit-landlord-review`: Tenant reviews landlord
- `file-dispute`: Initiate dispute resolution
- `resolve-dispute`: Close disputes (owner only)
- `end-rental`: Terminate rental agreement

#### Read-Only Functions

- `get-rental`: Retrieve rental details
- `get-payment`: View payment records
- `get-landlord-review`: Access review data
- `get-tenant-score`: Check tenant reputation
- `get-dispute`: View dispute information
- `get-rental-count`: Total rentals created
- `get-payment-count`: Total payments logged
- `get-tenant-rental-count`: Rentals per tenant
- `get-landlord-rental-count`: Rentals per landlord

## Testing

- Contract passes `clarinet check` validation
- 426 lines of clean, well-documented Clarity code
- No syntax errors
- All data structures properly typed

## Benefits

### For Tenants
- Build verifiable payment history
- Portable rental reputation across properties
- Protection from false landlord claims
- Ability to review landlord behavior

### For Landlords
- Screen tenants with verified history
- Confirm payment receipts on-chain
- Document issues through dispute system
- Build reputation through tenant reviews

### For the Ecosystem
- Immutable, transparent rental records
- Reduced fraud and disputes
- Fair treatment verification
- Decentralized trust system

## Security Considerations

- Authorization checks on all state-changing functions
- Tenant can only log payments for their own rentals
- Landlord can only verify their own received payments
- Only rental participants can file disputes
- Immutable records prevent history manipulation

## Technical Details

- **Language**: Clarity 2.0
- **Line Count**: 426 lines
- **Contract Status**: Passes clarinet check
- **No External Dependencies**: Self-contained implementation
- **No Cross-Contract Calls**: Standalone contract design

## Next Steps

After merge, potential enhancements could include:
- Multi-signature dispute resolution
- Payment escrow functionality
- Automated late payment penalties
- Landlord scoring system (tenant reviews of landlords)
- Integration with identity verification systems
