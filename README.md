# Rental Property Maintenance

A blockchain-based tenant-landlord maintenance request platform with contractor matching, work verification, and payment escrow for transparent and efficient property maintenance management.

## Overview

The Rental Property Maintenance platform streamlines the property maintenance workflow by connecting tenants, landlords, and contractors through a transparent, blockchain-based system. It automates request handling, contractor matching, payment escrow, and work verification to ensure quality repairs and timely payments.

## Features

### Core Functionality
- **Maintenance Request Management**: Tenants submit detailed maintenance requests
- **Contractor Matching**: Intelligent matching of contractors to maintenance jobs
- **Work Scheduling**: Coordinate repair appointments and timelines
- **Completion Verification**: Multi-party verification of completed work
- **Payment Escrow**: Secure payment holding until work completion
- **Property History Tracking**: Complete maintenance history per property

### For Tenants
- Submit maintenance requests with descriptions and urgency
- Track request status in real-time
- Verify completed work quality
- Rate contractor performance
- View maintenance history

### For Landlords
- Receive maintenance notifications
- Review and approve requests
- Select contractors from matches
- Release payments upon verification
- Monitor property maintenance records
- Track expenses and budgets

### For Contractors
- Receive job opportunities based on skills
- Submit bids for maintenance work
- Schedule work appointments
- Request payment upon completion
- Build reputation through ratings
- Track job history

## Smart Contract Architecture

### Maintenance Coordinator Contract
The `maintenance-coordinator` contract manages:
- Property and user registration
- Maintenance request submission and tracking
- Contractor bidding and selection
- Work scheduling and verification
- Payment escrow and release
- Rating and reputation system
- Complete maintenance history

## Technical Stack

- **Blockchain**: Stacks blockchain using Clarity smart contracts
- **Language**: Clarity
- **Development**: Clarinet framework
- **Testing**: Vitest with TypeScript

## Project Structure

```
Rental-property-maintenance/
├── contracts/           # Clarity smart contracts
├── tests/              # Contract test suites
├── settings/           # Network and deployment configurations
├── Clarinet.toml       # Project configuration
├── package.json        # Dependencies and scripts
└── README.md          # Project documentation
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v16 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/umaredotajr/Rental-property-maintenance.git

# Navigate to project directory
cd Rental-property-maintenance

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development console
clarinet console
```

## Usage

### Property Registration

1. **Register Property**: Landlord registers property with address and details
2. **Add Tenants**: Link tenant accounts to properties
3. **Register Contractors**: Contractors create profiles with skills

### Maintenance Workflow

1. **Tenant Request**: Submit maintenance issue with description
2. **Landlord Review**: Landlord reviews and approves request
3. **Contractor Matching**: System matches qualified contractors
4. **Bidding**: Contractors submit bids
5. **Selection**: Landlord selects contractor
6. **Escrow**: Payment held in contract
7. **Work Completion**: Contractor completes repairs
8. **Verification**: Tenant and landlord verify work
9. **Payment Release**: Funds released to contractor
10. **Rating**: Parties rate each other

## Benefits

### For Tenants
- Faster response to maintenance issues
- Transparent tracking of requests
- Quality assurance through verification
- Direct communication with all parties
- Historical record of all repairs

### For Landlords
- Streamlined maintenance management
- Vetted contractor network
- Payment security through escrow
- Reduced administrative overhead
- Complete property maintenance records
- Automated documentation for tax/legal

### For Contractors
- Steady stream of job opportunities
- Fair bidding process
- Guaranteed payment upon completion
- Reputation building through ratings
- Reduced payment disputes
- Digital work portfolio

## Data Structures

- **Properties**: Address, landlord, tenants, maintenance history
- **Maintenance Requests**: Issue type, urgency, status, costs
- **Contractor Profiles**: Skills, ratings, availability
- **Work Orders**: Scheduled work, verification, payments
- **Ratings**: Quality scores, reviews, feedback

## Security Considerations

- Principal-based authentication for all parties
- Payment escrow prevents fraud
- Multi-party verification for work completion
- Dispute resolution mechanisms
- Historical audit trail
- Privacy protection for tenant information

## Roadmap

- [ ] Phase 1: Core contract deployment and user registration
- [ ] Phase 2: Request and contractor matching system
- [ ] Phase 3: Escrow and payment processing
- [ ] Phase 4: Mobile apps for tenants and contractors
- [ ] Phase 5: Integration with property management software
- [ ] Phase 6: AI-powered contractor matching
- [ ] Phase 7: Insurance and warranty features

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or support:
- Open an issue on GitHub
- Contact the development team
- Join our community discussions

## Acknowledgments

Built to modernize property maintenance management, ensuring fair treatment for tenants, accountability for landlords, and secure payments for contractors through blockchain technology.

---

**Note**: This is a development project. Always conduct thorough testing and audits before deploying to production environments.
