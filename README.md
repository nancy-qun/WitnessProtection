# WitnessProtection

A multi-signature wallet smart contract for witness compensation requiring court and prosecutor approval on the Stacks blockchain.

## Overview

WitnessProtection is a Clarity smart contract designed to manage witness compensation payments with mandatory dual-authority approval. The contract ensures that payments to witnesses can only be executed after receiving approval from both court and prosecutor authorities, providing a transparent and accountable system for witness protection programs.

## Features

- **Dual-Authority Approval System**: Requires both court and prosecutor approval before any payment execution
- **Payment Request Management**: Track and manage multiple payment requests with unique identifiers
- **Witness Compensation Tracking**: Maintains records of total compensation paid to each witness
- **Secure Fund Management**: Contract holds funds and only releases them upon proper authorization
- **Audit Trail**: All payment requests include descriptions and timestamps for transparency
- **Prevention of Conflicts of Interest**: Witnesses cannot submit payment requests for themselves
- **Fund Deposits**: Anyone can deposit STX into the contract to fund witness compensation

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Contract Architecture

The contract utilizes:
- **Data Variables**: Store court authority, prosecutor authority, initialization status, and payment nonce
- **Data Maps**: Track payment requests and witness compensation totals
- **Public Functions**: 6 functions for contract initialization, payment management, and fund deposits
- **Read-Only Functions**: 8 functions for querying contract state

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-ALREADY-INITIALIZED | Contract has already been initialized |
| u102 | ERR-NOT-INITIALIZED | Contract has not been initialized |
| u103 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u104 | ERR-PAYMENT-NOT-FOUND | Payment request does not exist |
| u105 | ERR-ALREADY-APPROVED | Payment has already been approved by this authority |
| u106 | ERR-NOT-APPROVED | Payment has not received required approvals |
| u107 | ERR-ALREADY-EXECUTED | Payment has already been executed |
| u108 | ERR-INSUFFICIENT-FUNDS | Contract has insufficient funds for payment |
| u109 | ERR-INVALID-WITNESS | Invalid witness principal |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v14 or higher, optional for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WitnessProtection
```

2. Navigate to the contract directory:
```bash
cd WitnessProtection_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Initialize the Contract

The contract owner must initialize the contract with court and prosecutor authorities:

```clarity
(contract-call? .WitnessProtection initialize
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; court authority
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG   ;; prosecutor authority
)
```

### 2. Deposit Funds

Anyone can deposit STX into the contract:

```clarity
(contract-call? .WitnessProtection deposit u1000000) ;; 1 STX in microSTX
```

### 3. Submit Payment Request

Court or prosecutor can submit a payment request:

```clarity
(contract-call? .WitnessProtection submit-payment-request
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; witness principal
    u500000                                      ;; amount (0.5 STX)
    "Testimony compensation for Case #2024-001"  ;; description
)
;; Returns: (ok u0) - payment ID
```

### 4. Approve Payment

Court authority approves:

```clarity
(contract-call? .WitnessProtection approve-by-court u0)
```

Prosecutor authority approves:

```clarity
(contract-call? .WitnessProtection approve-by-prosecutor u0)
```

### 5. Execute Payment

After both approvals, anyone can execute the payment:

```clarity
(contract-call? .WitnessProtection execute-payment u0)
```

### 6. Query Functions

Check payment request status:

```clarity
(contract-call? .WitnessProtection get-payment-request u0)
```

Check witness total compensation:

```clarity
(contract-call? .WitnessProtection get-witness-compensation
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
)
```

Check contract balance:

```clarity
(contract-call? .WitnessProtection get-contract-balance)
```

Check if payment is fully approved:

```clarity
(contract-call? .WitnessProtection is-payment-approved u0)
```

## Contract Functions Documentation

### Public Functions

#### initialize

Initializes the contract with court and prosecutor authorities.

**Parameters:**
- `court` (principal): The court authority principal
- `prosecutor` (principal): The prosecutor authority principal

**Returns:** `(response bool uint)`

**Authorization:** Only contract owner

**Note:** Can only be called once

---

#### submit-payment-request

Submits a new payment request for a witness.

**Parameters:**
- `witness` (principal): The witness to be compensated
- `amount` (uint): Payment amount in microSTX
- `description` (string-ascii 256): Description of the payment

**Returns:** `(response uint uint)` - Returns payment ID on success

**Authorization:** Court or prosecutor authority only

**Validation:**
- Contract must be initialized
- Amount must be greater than zero
- Witness cannot be the same as submitter

---

#### approve-by-court

Court authority approves a payment request.

**Parameters:**
- `payment-id` (uint): The payment request ID

**Returns:** `(response bool uint)`

**Authorization:** Court authority only

**Validation:**
- Payment must exist
- Payment must not be already approved by court
- Payment must not be executed

---

#### approve-by-prosecutor

Prosecutor authority approves a payment request.

**Parameters:**
- `payment-id` (uint): The payment request ID

**Returns:** `(response bool uint)`

**Authorization:** Prosecutor authority only

**Validation:**
- Payment must exist
- Payment must not be already approved by prosecutor
- Payment must not be executed

---

#### execute-payment

Executes a payment after both approvals are received.

**Parameters:**
- `payment-id` (uint): The payment request ID

**Returns:** `(response bool uint)`

**Authorization:** Anyone can execute after approvals

**Validation:**
- Payment must have both court and prosecutor approvals
- Payment must not be already executed
- Contract must have sufficient funds

**Actions:**
- Transfers STX to witness
- Marks payment as executed
- Updates witness compensation total

---

#### deposit

Deposits STX into the contract.

**Parameters:**
- `amount` (uint): Amount to deposit in microSTX

**Returns:** `(response bool uint)`

**Authorization:** Anyone

**Validation:**
- Contract must be initialized
- Amount must be greater than zero

---

### Read-Only Functions

#### get-payment-request

Retrieves payment request details.

**Parameters:**
- `payment-id` (uint): The payment request ID

**Returns:** `(optional {...})` - Payment request data or none

---

#### get-witness-compensation

Gets total compensation paid to a witness.

**Parameters:**
- `witness` (principal): The witness principal

**Returns:** `(response uint uint)`

---

#### get-court-authority

Returns the court authority principal.

**Returns:** `(response (optional principal) uint)`

---

#### get-prosecutor-authority

Returns the prosecutor authority principal.

**Returns:** `(response (optional principal) uint)`

---

#### get-contract-balance

Returns the contract's STX balance.

**Returns:** `(response uint uint)`

---

#### get-payment-nonce

Returns the current payment nonce (next payment ID).

**Returns:** `(response uint uint)`

---

#### is-contract-initialized

Checks if the contract has been initialized.

**Returns:** `(response bool uint)`

---

#### is-payment-approved

Checks if a payment has both required approvals.

**Parameters:**
- `payment-id` (uint): The payment request ID

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract with authorities:
```bash
clarinet contract call WitnessProtection initialize <court-address> <prosecutor-address> --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Audit the contract thoroughly before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize with production authorities:
```bash
clarinet contract call WitnessProtection initialize <court-address> <prosecutor-address> --mainnet
```

### Post-Deployment Steps

1. Verify contract deployment on explorer
2. Test initialization function
3. Deposit initial funds
4. Verify read-only functions return expected values
5. Document deployed contract address
6. Set up monitoring for contract events

## Security Notes

### Security Features

1. **Dual-Authority Control**: No single entity can execute payments unilaterally
2. **Immutable Authorities**: Once initialized, court and prosecutor authorities cannot be changed
3. **One-Time Initialization**: Prevents re-initialization attacks
4. **Execution Protection**: Multiple safeguards prevent double-spending and unauthorized execution
5. **Balance Verification**: Contract verifies sufficient funds before execution
6. **Self-Interest Prevention**: Witnesses cannot submit requests for themselves

### Best Practices

1. **Authority Selection**: Choose court and prosecutor principals carefully - they cannot be changed after initialization
2. **Key Management**: Secure private keys for authority accounts with hardware wallets or multi-signature setups
3. **Fund Management**: Monitor contract balance regularly and maintain adequate funds
4. **Payment Verification**: Review payment requests and descriptions before approval
5. **Audit Trail**: Keep external records of payment requests for auditing purposes
6. **Regular Monitoring**: Monitor contract activity for unusual patterns

### Known Limitations

1. **No Authority Rotation**: Authorities cannot be updated after initialization
2. **No Payment Cancellation**: Once submitted, payment requests cannot be cancelled
3. **No Approval Revocation**: Approvals cannot be withdrawn once given
4. **No Fund Withdrawal**: Contract owner cannot withdraw funds directly
5. **Description Length**: Payment descriptions limited to 256 ASCII characters

### Audit Recommendations

Before production use, consider:
- Formal security audit by qualified blockchain security firm
- Comprehensive test suite covering all edge cases
- Integration testing with testnet deployment
- Review of access control mechanisms
- Testing of error handling and edge cases
- Gas optimization analysis

## Development

### Project Structure

```
WitnessProtection/
├── README.md
└── WitnessProtection_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── WitnessProtection.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── tests/
```

### Testing

Run Clarinet tests:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

Interactive console:
```bash
clarinet console
```

## License

Please specify your license here.

## Contributing

Contributions are welcome. Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature payment approval system
- Payment request tracking
- Witness compensation management
- Fund deposit functionality
