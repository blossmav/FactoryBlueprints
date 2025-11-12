# 🏭 Factory Blueprints

**An industrial manufacturing NFT system on the Stacks blockchain**

## Overview

Factory Blueprints is an industrial-themed NFT smart contract that enables users to manufacture, manage, and trade production blueprints. Each blueprint is a unique, non-fungible token representing manufacturing specifications, processes, and components for industrial production.

## Key Features

### 🔧 Blueprint Manufacturing
- **Director Manufacturing**: Factory director can manufacture blueprints for any recipient
- **Public Manufacturing**: Certified engineers can manufacture their own blueprints
- **Batch Production**: Manufacture up to 10 blueprints in a single production run

### 📋 Blueprint Specifications
Each production blueprint contains:
- **Serial Number**: Unique manufacturing identifier
- **Manufacturing Process**: The production method and procedures
- **Production Line**: The assembly line or department
- **Components**: Bill of materials and parts list

### 🔒 Security Features
- **Blueprint Lock**: Prevent unauthorized shipment (transfer)
- **Operator System**: Delegate blueprint management to certified operators
- **Shipping Authorizations**: Grant blanket permissions to logistics partners

### 💰 Industrial Marketplace
- List blueprints for sale with custom pricing
- 5% royalty on all transactions (configurable up to 20%)
- Automatic payment distribution to revenue account and sellers
- Delist blueprints at any time

### 🚚 Advanced Functions
- **Ship Blueprints**: Transfer ownership between factories
- **Safe Ship**: Include tracking manifests for transaction records
- **Decommission Blueprints**: Permanently destroy obsolete blueprints
- **Lock Management**: Enable/disable shipment protection

## Smart Contract Functions

### For Blueprint Owners

```clarity
;; Manufacture your own blueprint (requires certified engineer status or zero material cost)
(public-manufacture-blueprint serial-number manufacturing-process production-line components)

;; Ship a blueprint to another owner
(ship-blueprint blueprint-id sender recipient)

;; List blueprint on the marketplace
(list-blueprint-for-sale blueprint-id price)

;; Acquire a blueprint from the marketplace
(acquire-blueprint blueprint-id)

;; Activate lock protection
(activate-lock blueprint-id)

;; Decommission a blueprint
(decommission-blueprint blueprint-id)
```

### For Factory Director

```clarity
;; Manufacture blueprint for any recipient
(manufacture-blueprint recipient serial-number manufacturing-process production-line components)

;; Manufacture multiple blueprints (batch production)
(manufacture-batch recipient count base-serial manufacturing-process production-line)

;; Manage certified engineers
(add-certified-engineer user)
(batch-add-certified-engineers users)

;; Set material cost for manufacturing
(set-material-cost new-cost)

;; Configure royalty rate
(set-royalty-rate new-rate)

;; Production controls
(halt-production)
(resume-production)
```

### Read-Only Functions

```clarity
;; Get blueprint information
(get-blueprint-specifications blueprint-id)
(get-blueprint-owner blueprint-id)
(get-blueprint-market-price blueprint-id)

;; Check inventory and status
(blueprint-balance-of owner)
(total-blueprints-manufactured)
(is-blueprint-lock-active blueprint-id)

;; Get system configuration
(get-inventory-capacity)
(get-material-cost)
(get-royalty-info)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-director-only | Action restricted to factory director |
| u101 | err-not-blueprint-owner | User doesn't own the blueprint |
| u102 | err-blueprint-not-manufactured | Blueprint doesn't exist |
| u103 | err-warehouse-locked | Warehouse metadata is permanently locked |
| u104 | err-inventory-exceeded | Maximum blueprints manufactured |
| u105 | err-batch-limit-exceeded | Too many blueprints in batch |
| u106 | err-production-halted | Production system is offline |
| u107 | err-invalid-royalty-rate | Royalty rate exceeds maximum |
| u108 | err-blueprint-manufactured | Blueprint already exists |
| u109 | err-insufficient-materials | Not enough STX for manufacturing |
| u110 | err-shipment-blocked | Blueprint lock is active |

## Configuration

### Default Settings
- **Inventory Capacity**: 10,000 blueprints
- **Royalty Rate**: 5% (500 basis points)
- **Material Cost**: 0 microSTX (free manufacturing)
- **Production**: Active
- **Warehouse**: Unlocked (metadata can be updated)

### Royalty System
The contract implements a marketplace royalty system:
- Default: 5% of sale price
- Configurable: 0% to 20%
- Distributed to revenue account
- Remaining amount sent to blueprint owner

## Security Considerations

1. **Lock Protection**: Blueprints with active locks cannot be shipped or decommissioned
2. **Production Control**: Director can halt all manufacturing operations
3. **Warehouse Locking**: Metadata can be permanently locked
4. **Operator System**: Delegate management without transferring ownership
5. **Emergency Withdrawal**: Director can extract contract balance

## Industrial Terminology

- **Manufacturing**: The process of creating new blueprints (minting)
- **Shipping**: Transferring blueprints between owners
- **Decommissioning**: Permanently destroying blueprints (burning)
- **Production Line**: Category or type of blueprint
- **Serial Number**: Unique identifier for each blueprint
- **Certified Engineer**: Authorized user who can manufacture blueprints
- **Operator**: Delegated manager of specific blueprints
- **Inventory**: Total count of blueprints owned

## Use Cases

- **Supply Chain Management**: Track manufacturing designs and specifications
- **IP Licensing**: Trade intellectual property and designs
- **Quality Control**: Represent certifications and standards
- **Equipment Documentation**: Digital twins of machinery blueprints
- **Production Scheduling**: Represent manufacturing orders
- **Industrial Gaming**: Factory simulation and tycoon games
- **CAD/CAM Assets**: 3D design and manufacturing files

## Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Development

Built with Clarity smart contract language for the Stacks blockchain.

### Requirements
- Stacks blockchain node
- Clarity CLI
- Clarinet for testing

### Testing
```bash
clarinet test
clarinet check
```

## Production Workflow

### Manufacturing Process
1. Acquire materials (if cost > 0)
2. Create serial number and specifications
3. Assign to production line
4. Add components list
5. Mint blueprint NFT

### Shipping Process
1. Verify owner authorization
2. Check lock status
3. Update inventory records
4. Transfer blueprint ownership

### Marketplace Process
1. List blueprint with price
2. Calculate royalty fee
3. Process payments
4. Complete shipment

## Quality Assurance

All blueprints undergo the following checks:
- Serial number validation
- Process specification verification
- Production line assignment
- Component list validation
- Inventory capacity verification

