# Product Warranty Management Smart Contract

A comprehensive Clarity smart contract for managing product warranties, claims, and manufacturer verification on the Stacks blockchain.

## Overview

This smart contract provides a decentralized solution for product warranty management, enabling manufacturers to register products, consumers to register warranties, and both parties to manage warranty claims transparently and immutably.

## Features

### 🏭 Manufacturer Management
- **Authorization System**: Contract owner can add/remove authorized manufacturers
- **Manufacturer Verification**: Only verified manufacturers can register products and process claims
- **Multi-Manufacturer Support**: Multiple manufacturers can operate independently on the same contract

### 📦 Product Registration
- **Product Catalog**: Manufacturers register products with name, model, and warranty duration
- **Warranty Terms**: Define warranty duration in blocks at product registration
- **Product Lifecycle**: Activate/deactivate products as needed
- **Immutable Records**: All product registrations are permanently recorded

### 🎫 Warranty Management
- **Unique Serial Numbers**: Each warranty tied to a unique product serial number
- **Automatic Expiry**: Expiry dates calculated automatically based on purchase date and warranty duration
- **Ownership Transfer**: Warranties can be transferred to new owners (e.g., resale scenarios)
- **Validity Checking**: Real-time warranty status verification
- **User Portfolio**: Track all warranties owned by each user

### 🔧 Claims Processing
- **Claim Filing**: Warranty owners can file claims with issue descriptions
- **Status Tracking**: Claims have statuses (pending, approved, rejected, completed)
- **Resolution Notes**: Manufacturers can add resolution details
- **Access Control**: Only the warranty owner can file claims; only the manufacturer can update them

## Contract Architecture

### Data Structures

**Products**
```clarity
{
  manufacturer: principal,
  product-name: string-ascii 50,
  model: string-ascii 30,
  warranty-duration: uint,
  created-at: uint,
  active: bool
}
```

**Warranties**
```clarity
{
  product-id: uint,
  owner: principal,
  purchase-date: uint,
  expiry-date: uint,
  serial-number: string-ascii 50,
  active: bool
}
```

**Claims**
```clarity
{
  warranty-id: uint,
  claimant: principal,
  issue-description: string-ascii 200,
  claim-date: uint,
  status: string-ascii 20,
  resolution: optional string-ascii 200
}
```

## Usage Guide

### For Contract Owners

**Add a Manufacturer**
```clarity
(contract-call? .warranty-contract add-manufacturer 'SP2MANUFACTURER...)
```

**Remove a Manufacturer**
```clarity
(contract-call? .warranty-contract remove-manufacturer 'SP2MANUFACTURER...)
```

### For Manufacturers

**Register a Product**
```clarity
(contract-call? .warranty-contract register-product 
  "Laptop Pro" 
  "LP-2024" 
  u52560) ;; ~1 year warranty (10 min blocks)
```

**Deactivate a Product**
```clarity
(contract-call? .warranty-contract deactivate-product u1)
```

**Update Claim Status**
```clarity
(contract-call? .warranty-contract update-claim-status 
  u1 
  "approved" 
  (some "Replacement unit shipped"))
```

### For Consumers

**Register a Warranty**
```clarity
(contract-call? .warranty-contract register-warranty 
  u1                    ;; product-id
  "SN123456789"         ;; serial-number
  u100000)              ;; purchase-date (block height)
```

**Transfer Warranty**
```clarity
(contract-call? .warranty-contract transfer-warranty 
  u1 
  'SP2NEWOWNER...)
```

**File a Claim**
```clarity
(contract-call? .warranty-contract file-claim 
  u1 
  "Screen flickering issue after 3 months of use")
```

### Read-Only Queries

**Check Warranty Validity**
```clarity
(contract-call? .warranty-contract check-warranty-validity u1)
;; Returns: {valid: bool, expiry-date: uint, active: bool}
```

**Get Product Details**
```clarity
(contract-call? .warranty-contract get-product u1)
```

**Get Warranty by Serial Number**
```clarity
(contract-call? .warranty-contract get-warranty-by-serial "SN123456789")
```

**Get User's Warranties**
```clarity
(contract-call? .warranty-contract get-user-warranties 'SP2USER...)
```

**Check Manufacturer Status**
```clarity
(contract-call? .warranty-contract is-manufacturer-registered 'SP2MANUFACTURER...)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks permission for this operation |
| u101 | ERR_NOT_FOUND | Requested resource doesn't exist |
| u102 | ERR_ALREADY_EXISTS | Resource already exists (e.g., duplicate serial) |
| u103 | ERR_EXPIRED | Warranty has expired |
| u104 | ERR_INVALID_DURATION | Invalid warranty duration or date |
| u105 | ERR_CLAIM_EXISTS | Claim already exists |
| u106 | ERR_INVALID_STATUS | Invalid status value |
| u107 | ERR_NOT_ACTIVE | Product or warranty is not active |

## Security Features

✅ **Authorization Controls**: Multi-level permission system (owner, manufacturer, consumer)  
✅ **Expiry Validation**: Automatic checks prevent claims on expired warranties  
✅ **Duplicate Prevention**: Serial numbers are unique across the system  
✅ **Immutable Records**: All transactions are permanently recorded on-chain  
✅ **Active Status Checks**: Prevents operations on deactivated products/warranties  
✅ **Owner Verification**: Only warranty owners can file claims or transfer ownership  

## Limitations

- Maximum 100 warranties per user (can be increased)
- Maximum 1000 warranties per product (can be increased)
- Serial numbers limited to 50 ASCII characters
- Issue descriptions limited to 200 ASCII characters
- Resolution notes limited to 200 ASCII characters

## Use Cases

1. **Electronics Manufacturing**: Track warranties for smartphones, laptops, appliances
2. **Automotive Industry**: Manage vehicle warranties and service claims
3. **Home Appliances**: Refrigerators, washing machines, HVAC systems
4. **Consumer Electronics**: TVs, cameras, audio equipment
5. **Industrial Equipment**: Machinery warranties and maintenance claims
6. **Second-Hand Markets**: Transfer warranties during resale

## Benefits

🔒 **Transparency**: All warranty terms and claims are publicly verifiable  
⚡ **Efficiency**: Automated expiry calculation and status tracking  
💰 **Cost Reduction**: Eliminates paper-based warranty systems  
🌍 **Accessibility**: 24/7 warranty verification from anywhere  
📊 **Analytics**: Manufacturers can track warranty claim patterns  
🤝 **Trust**: Immutable records prevent warranty fraud  

## Development & Testing

**Prerequisites**
- Clarity CLI or Clarinet
- Stacks blockchain testnet access

**Deployment**
1. Deploy contract to testnet/mainnet
2. Initialize contract owner as first manufacturer
3. Add additional manufacturers as needed
4. Start registering products

**Testing Checklist**
- [ ] Manufacturer authorization
- [ ] Product registration and deactivation
- [ ] Warranty registration with valid/invalid data
- [ ] Warranty transfer functionality
- [ ] Claim filing and status updates
- [ ] Expiry validation
- [ ] Serial number uniqueness
- [ ] Read-only function accuracy

