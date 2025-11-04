
A blockchain-based pharmaceutical tracking system that monitors medication expiration dates and prevents the distribution of expired or unsafe medicines through immutable on-chain records.

## Overview

This smart contract provides a decentralized registry for pharmaceutical products, enabling manufacturers, distributors, pharmacies, and regulatory authorities to track drug batches from production to disposal. The system creates a tamper-proof record of each medication's lifecycle, including manufacturing dates, expiration dates, and distribution status.

## Core Features

### Drug Registration
- Register new pharmaceutical products with unique batch identifiers
- Record manufacturing dates, expiration dates, and product specifications
- Store manufacturer information and regulatory compliance data
- Track batch quantities and remaining stock levels

### Expiry Monitoring
- Automatic expiry status checking based on blockchain time
- Flag medications approaching expiration (warning period)
- Mark expired drugs as unsafe for distribution
- Generate alerts for batches nearing their expiration date

### Distribution Tracking
- Record distribution events from manufacturers to distributors
- Track pharmacy inventory and stock movements
- Monitor chain of custody for pharmaceutical products
- Prevent distribution of expired medications

### Regulatory Compliance
- Authority-based permissions for regulatory oversight
- Recall management for unsafe medication batches
- Audit trail for all distribution activities
- Compliance reporting and verification

### Safety Controls
- Block sales and transfers of expired medications
- Verify medication authenticity before distribution
- Track disposal of expired pharmaceutical products
- Maintain integrity of supply chain data

## Key Benefits

- **Patient Safety**: Prevents expired medications from reaching consumers
- **Supply Chain Transparency**: Complete visibility into drug distribution
- **Regulatory Compliance**: Immutable audit trails for authorities
- **Counterfeit Prevention**: Verifiable authenticity of pharmaceutical products
- **Inventory Management**: Real-time tracking of stock levels and expiration dates
- **Liability Protection**: Clear records of handling and distribution

## Technical Architecture

The contract implements:
- Batch-level tracking with unique identifiers
- Time-based expiry validation using block height
- Role-based access control (manufacturers, distributors, authorities)
- Comprehensive data structures for drug metadata
- Event logging for critical operations
- Safety checks preventing expired drug distribution

## Data Structures

### Drug Batch Record
- Batch ID and product name
- Manufacturer principal
- Manufacturing and expiration timestamps
- Current quantity and distribution status
- Regulatory approval status
- Recall flag and disposal record

### Distribution Event
- Sender and recipient principals
- Transfer timestamp and quantity
- Batch verification data
- Chain of custody information

## Usage Scenarios

### Manufacturer Operations
1. Register new drug batches after production
2. Set accurate expiration dates per regulatory requirements
3. Initiate distribution to authorized distributors
4. Monitor batch status throughout lifecycle

### Distributor/Pharmacy Operations
1. Receive drug batches from manufacturers
2. Verify authenticity and expiration status
3. Track inventory levels and upcoming expirations
4. Report disposal of expired medications

### Regulatory Authority Operations
1. Monitor pharmaceutical supply chain
2. Verify compliance with safety regulations
3. Issue recalls for unsafe medications
4. Audit distribution records

## Safety Mechanisms

- Expiration date validation on all transfers
- Automated status updates based on time
- Recall prevention of distribution
- Disposal tracking for expired drugs
- Authority override capabilities for emergencies

## Development

Built with Clarity smart contract language for Stacks blockchain.

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity syntax
- Familiarity with blockchain concepts

### Setup
```bash
clarinet check
clarinet test
```

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome. Please follow existing code style and include tests for new features.
