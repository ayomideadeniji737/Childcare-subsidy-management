# Childcare Subsidy Management

A blockchain-based government childcare assistance platform managing eligibility verification, provider payments, and family reimbursements.

## Overview

This smart contract system provides a transparent and efficient solution for managing government childcare subsidies. The platform handles family eligibility verification, childcare provider enrollment, automated payment processing, attendance tracking, and reimbursement management.

## Features

### Family Management
- Family registration with income verification
- Eligibility assessment and approval
- Subsidy amount calculation
- Child enrollment tracking
- Benefit usage monitoring

### Provider Management
- Childcare provider registration
- Licensing and certification verification
- Capacity and availability tracking
- Payment processing
- Quality rating system

### Subsidy Operations
- Automated subsidy calculations
- Payment processing to providers
- Direct family reimbursements
- Attendance-based disbursements
- Budget tracking and allocation

### Attendance Tracking
- Daily attendance logging
- Automated payment triggers
- Verification and dispute resolution
- Historical attendance records

### Payment Processing
- Provider payment automation
- Family reimbursement handling
- Payment schedules and cycles
- Transaction history
- Balance management

### Compliance & Reporting
- Eligibility documentation
- Payment audit trails
- Utilization statistics
- Program impact metrics
- Regulatory compliance

## Contract: subsidy-manager

The main smart contract coordinating all subsidy management operations.

### Key Functions

#### Family Operations
- `register-family`: Register families for subsidy assistance
- `update-family-income`: Update income for re-verification
- `add-child`: Enroll children in subsidy program
- `claim-reimbursement`: Request family reimbursements

#### Provider Operations
- `register-provider`: Register childcare providers
- `update-capacity`: Modify provider capacity
- `submit-attendance`: Log child attendance
- `request-payment`: Request subsidy payments

#### Administrative
- `verify-family-eligibility`: Approve family eligibility
- `verify-provider`: Approve provider registration
- `process-payment`: Execute subsidy payments
- `update-subsidy-rate`: Modify subsidy amounts

#### Analytics
- `get-family-details`: Retrieve family information
- `get-provider-details`: View provider data
- `get-program-metrics`: Access system statistics
- `get-payment-history`: View transaction records

## Deployment

1. Install Clarinet
2. Clone repository
3. Run `clarinet check`
4. Deploy with `clarinet deploy`

## License

MIT License
