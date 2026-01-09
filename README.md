## Overview

Exportix is a blockchain-based fraud-proof trade verification system for import/export operations. It provides immutable document management, trade verification, and dispute resolution mechanisms to ensure transparency and trust in international trade.

## Features

### Core Functionality
- **Trade Document Management**: Secure storage and verification of trade documents
- **Multi-party Verification**: Exporters, importers, and customs authorities can verify trades
- **Fraud Detection**: Built-in mechanisms to detect and prevent fraudulent trade activities
- **Dispute Resolution**: On-chain dispute handling with evidence submission
- **Document Integrity**: Hash-based verification ensures document authenticity
- **Compliance Tracking**: Track regulatory compliance status for each trade

### Key Components
- **Trade Registration**: Register new import/export trades with complete documentation
- **Document Verification**: Verify authenticity of trade documents using cryptographic hashes
- **Status Tracking**: Real-time status updates throughout the trade lifecycle
- **Authority Management**: Role-based access control for different trade participants
- **Audit Trail**: Complete immutable history of all trade activities

## Smart Contract Architecture

The Exportix system consists of a single main contract:

### `exportix-core.clar`
- Trade registration and management
- Document verification system
- Multi-party authorization
- Fraud detection mechanisms
- Dispute resolution
- Compliance tracking

## Data Structures

### Trade Record
```clarity
{
  trade-id: uint,
  exporter: principal,
  importer: principal,
  customs-authority: (optional principal),
  trade-value: uint,
  commodity: (string-ascii 100),
  origin-country: (string-ascii 50),
  destination-country: (string-ascii 50),
  document-hash: (buff 32),
  status: (string-ascii 20),
  created-at: uint,
  verified-by: (list 10 principal),
  is-disputed: bool,
  compliance-score: uint
}
```

### Document Record
```clarity
{
  document-id: uint,
  trade-id: uint,
  document-type: (string-ascii 50),
  document-hash: (buff 32),
  uploaded-by: principal,
  verified: bool,
  verification-count: uint,
  created-at: uint
}
```

## Usage

### For Exporters
1. Register a new trade with complete documentation
2. Upload required trade documents
3. Submit for verification by importers and customs
4. Track trade status throughout the process

### For Importers  
1. Verify trade details and documentation
2. Confirm receipt of goods
3. Report any discrepancies or issues
4. Complete the trade verification process

### For Customs Authorities
1. Review and verify trade documentation
2. Check compliance with regulations
3. Approve or flag trades for investigation
4. Maintain audit trails for regulatory purposes

### For Auditors
1. Access complete trade history
2. Verify document integrity
3. Investigate disputed trades
4. Generate compliance reports

## Security Features

- **Multi-signature Verification**: Requires multiple parties to verify trades
- **Hash-based Document Integrity**: Ensures documents haven't been tampered with
- **Role-based Access Control**: Different permissions for different user types
- **Fraud Detection**: Automatic flagging of suspicious activities
- **Immutable Audit Trail**: Complete history that cannot be altered
- **Dispute Resolution**: Fair and transparent dispute handling process

## Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- Node.js and npm

### Setup
```bash
git clone <repository-url>
cd exportix
clarinet check
npm install
```

### Testing
```bash
clarinet test
npm test
```

### Deployment
```bash
clarinet deploy
```

## API Reference

### Read-Only Functions
- `get-trade(trade-id)`: Get trade details by ID
- `get-document(document-id)`: Get document details by ID
- `get-trade-status(trade-id)`: Get current trade status
- `get-verification-count(trade-id)`: Get number of verifications
- `is-trade-disputed(trade-id)`: Check if trade is under dispute
- `get-compliance-score(trade-id)`: Get trade compliance score

### Public Functions
- `register-trade()`: Register a new trade
- `upload-document()`: Upload trade documentation
- `verify-trade()`: Verify a trade as a participant
- `dispute-trade()`: File a dispute against a trade
- `resolve-dispute()`: Resolve an existing dispute
- `update-trade-status()`: Update trade status
- `verify-document()`: Verify document authenticity

## License

MIT License

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Support

For support and questions, please open an issue in the GitHub repository.

---

**Exportix** - Bringing transparency and trust to global trade through blockchain technology.