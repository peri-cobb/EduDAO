# EduDAO

A decentralized autonomous organization for curriculum development where qualified educators can propose, vote on, and approve educational curricula through a consensus mechanism.

## Overview

EduDAO is a blockchain-based protocol built on Stacks that enables collaborative curriculum development through pedagogical consensus. The platform allows registered educators to create curriculum proposals, participate in democratic voting, and collectively approve educational content in a transparent and decentralized manner.

## Features

- **Educator Registration**: Self-service registration system for educators with specialization tracking
- **Proposal Creation**: Active educators can submit curriculum proposals with detailed metadata
- **Democratic Voting**: One-educator-one-vote system with time-bound voting periods
- **Quorum Requirements**: 50% educator participation required for proposal execution
- **Approval System**: Simple majority voting determines proposal approval
- **Content Integrity**: IPFS hash storage for immutable curriculum content
- **Access Control**: Role-based permissions for educators and contract owner
- **Transparent Tracking**: Complete vote history and proposal status visibility

## Technical Specifications

### Blockchain
- **Platform**: Stacks
- **Language**: Clarity 3.0
- **Epoch**: Latest

### Smart Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1008 blocks | Approximately 1 week (10-minute blocks) |
| Quorum Percentage | 50% | Minimum educator participation required |
| Clarity Version | 3 | Smart contract language version |

### Data Structures

**Educators Map**
```clarity
{
  registered-at: uint,
  specialization: (string-ascii 50),
  is-active: bool
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-utf8 100),
  description: (string-utf8 500),
  subject-area: (string-ascii 50),
  target-level: (string-ascii 30),
  content-hash: (string-ascii 64),
  votes-for: uint,
  votes-against: uint,
  created-at: uint,
  voting-ends-at: uint,
  is-approved: bool,
  is-executed: bool
}
```

**Curricula Map**
```clarity
{
  proposal-id: uint,
  title: (string-utf8 100),
  description: (string-utf8 500),
  subject-area: (string-ascii 50),
  target-level: (string-ascii 30),
  content-hash: (string-ascii 64),
  approved-at: uint,
  proposer: principal
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Stacks CLI](https://github.com/hirosystems/stacks.js) (optional, for deployment)
- Node.js (v16 or higher, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EduDAO
```

2. Navigate to the contract directory:
```bash
cd EduDAO_contract
```

3. Install dependencies:
```bash
clarinet integrate
```

4. Run tests:
```bash
clarinet test
```

5. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Register as an Educator

```clarity
(contract-call? .EduDAO register-educator "Mathematics")
```

### Create a Curriculum Proposal

```clarity
(contract-call? .EduDAO create-proposal
  u"Advanced Calculus Curriculum"
  u"Comprehensive curriculum covering differential and integral calculus with real-world applications"
  "Mathematics"
  "Undergraduate"
  "QmX7... (IPFS hash)")
```

### Vote on a Proposal

```clarity
;; Vote in favor
(contract-call? .EduDAO vote-on-proposal u0 true)

;; Vote against
(contract-call? .EduDAO vote-on-proposal u0 false)
```

### Execute a Proposal

```clarity
(contract-call? .EduDAO execute-proposal u0)
```

### Query Functions

```clarity
;; Get educator information
(contract-call? .EduDAO get-educator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .EduDAO get-proposal u0)

;; Check voting status
(contract-call? .EduDAO get-voting-status u0)

;; Get approved curriculum
(contract-call? .EduDAO get-curriculum u0)

;; Check if address is an active educator
(contract-call? .EduDAO is-active-educator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total educators count
(contract-call? .EduDAO get-total-educators)
```

## Contract Functions Documentation

### Public Functions

#### `register-educator`
Registers a new educator in the system.

**Parameters:**
- `specialization` (string-ascii 50): Educator's area of expertise

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-ALREADY-REGISTERED (u101)`: Address is already registered

---

#### `deactivate-educator`
Deactivates an educator's status (self-service or admin action).

**Parameters:**
- `educator` (principal): Address of the educator to deactivate

**Returns:** `(response bool uint)`

**Authorization:** Only the educator themselves or contract owner

**Errors:**
- `ERR-NOT-REGISTERED (u102)`: Educator not found
- `ERR-NOT-AUTHORIZED (u100)`: Caller lacks permission

---

#### `create-proposal`
Creates a new curriculum proposal.

**Parameters:**
- `title` (string-utf8 100): Proposal title
- `description` (string-utf8 500): Detailed description
- `subject-area` (string-ascii 50): Academic subject area
- `target-level` (string-ascii 30): Education level (e.g., "Undergraduate")
- `content-hash` (string-ascii 64): IPFS or content hash

**Returns:** `(response uint uint)` - Returns the new proposal ID

**Authorization:** Active educators only

**Errors:**
- `ERR-NOT-REGISTERED (u102)`: Caller is not a registered educator
- `ERR-NOT-AUTHORIZED (u100)`: Educator is inactive

---

#### `vote-on-proposal`
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `vote-for` (bool): true for approval, false for rejection

**Returns:** `(response bool uint)`

**Authorization:** Active educators only

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u103)`: Invalid proposal ID
- `ERR-NOT-REGISTERED (u102)`: Caller is not registered
- `ERR-NOT-AUTHORIZED (u100)`: Educator is inactive
- `ERR-VOTING-CLOSED (u105)`: Voting period has ended
- `ERR-ALREADY-VOTED (u104)`: Educator has already voted

---

#### `execute-proposal`
Finalizes voting and approves curriculum if conditions are met.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response {approved: bool, curriculum-id: uint} uint)`

**Conditions:**
- Voting period must have ended
- Proposal must not be already executed
- Quorum requirement must be met (50% of educators)
- Simple majority (votes-for > votes-against) for approval

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u103)`: Invalid proposal ID
- `ERR-VOTING-CLOSED (u105)`: Voting still active
- `ERR-NOT-AUTHORIZED (u100)`: Already executed
- `ERR-INVALID-QUORUM (u107)`: Insufficient participation

---

### Read-Only Functions

#### `get-educator`
Returns educator information for a given address.

**Parameters:**
- `educator` (principal): Educator's address

**Returns:** `(response (optional educator-data) uint)`

---

#### `get-proposal`
Returns proposal details.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(response (optional proposal-data) uint)`

---

#### `get-vote`
Returns vote information for a specific educator on a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter's address

**Returns:** `(response (optional vote-data) uint)`

---

#### `get-curriculum`
Returns approved curriculum details.

**Parameters:**
- `curriculum-id` (uint): Curriculum ID

**Returns:** `(response (optional curriculum-data) uint)`

---

#### `get-total-educators`
Returns the total number of active educators.

**Returns:** `(response uint uint)`

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(response uint uint)`

---

#### `get-curriculum-count`
Returns the total number of approved curricula.

**Returns:** `(response uint uint)`

---

#### `is-active-educator`
Checks if an address is a registered and active educator.

**Parameters:**
- `educator` (principal): Address to check

**Returns:** `(response bool uint)`

---

#### `get-voting-status`
Returns comprehensive voting status for a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:**
```clarity
(response {
  votes-for: uint,
  votes-against: uint,
  total-votes: uint,
  voting-ends-at: uint,
  is-active: bool,
  is-executed: bool,
  is-approved: bool
} uint)
```

---

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet deployments generate --testnet
```

2. Update deployment settings in `settings/Testnet.toml`

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet and devnet

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review and configure `settings/Mainnet.toml`

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract deployment:
```bash
clarinet deployments check --mainnet
```

### Post-Deployment Steps

1. Verify contract on Stacks explorer
2. Document contract address
3. Register initial educators
4. Update frontend configuration with contract address

## Security Notes

### Access Controls

- **Educator Registration**: Open to all addresses, but requires active status for participation
- **Proposal Creation**: Restricted to active educators only
- **Voting**: Limited to one vote per educator per proposal
- **Educator Deactivation**: Self-service or contract owner only

### Safety Features

- **No Token Transfer**: Contract does not handle STX or token transfers
- **Time-Bound Voting**: Proposals have fixed voting periods
- **Immutable Votes**: Cannot change vote after casting
- **Quorum Protection**: Prevents minority approval through participation requirements
- **Double-Vote Prevention**: Built-in protection against voting multiple times
- **Execution Protection**: Proposals can only be executed once

### Known Limitations

1. **No Vote Delegation**: Educators must vote directly
2. **Fixed Voting Period**: Cannot be adjusted per proposal
3. **No Proposal Amendment**: Proposals cannot be modified after creation
4. **No Vote Withdrawal**: Votes are final once cast
5. **Static Quorum**: 50% quorum is hardcoded and cannot be changed

### Audit Recommendations

Before production use, consider:
- Independent security audit
- Comprehensive test coverage (unit, integration, property-based)
- Formal verification of critical functions
- Gas optimization analysis
- Front-running attack analysis
- Admin key management review

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-REGISTERED | Educator already registered |
| u102 | ERR-NOT-REGISTERED | Educator not found in registry |
| u103 | ERR-PROPOSAL-NOT-FOUND | Invalid proposal ID |
| u104 | ERR-ALREADY-VOTED | Educator has already voted on this proposal |
| u105 | ERR-VOTING-CLOSED | Voting period has ended or not yet started |
| u106 | ERR-PROPOSAL-NOT-APPROVED | Proposal did not pass approval |
| u107 | ERR-INVALID-QUORUM | Insufficient voter participation |

## Workflow Example

### Complete Curriculum Approval Flow

1. **Educator Registration**
```clarity
;; Alice registers as a math educator
(contract-call? .EduDAO register-educator "Mathematics")
```

2. **Proposal Creation**
```clarity
;; Alice creates a new curriculum proposal
(contract-call? .EduDAO create-proposal
  u"Algebra I Curriculum"
  u"Foundational algebra curriculum for high school students"
  "Mathematics"
  "High School"
  "QmYwAPJzv5CZsnA636s5UmU...")
;; Returns: (ok u0)
```

3. **Community Voting**
```clarity
;; Bob votes in favor
(contract-call? .EduDAO vote-on-proposal u0 true)

;; Carol votes in favor
(contract-call? .EduDAO vote-on-proposal u0 true)

;; Dave votes against
(contract-call? .EduDAO vote-on-proposal u0 false)
```

4. **Check Voting Status**
```clarity
(contract-call? .EduDAO get-voting-status u0)
;; Returns: {votes-for: u2, votes-against: u1, ...}
```

5. **Execute Proposal** (after voting period ends)
```clarity
(contract-call? .EduDAO execute-proposal u0)
;; Returns: (ok {approved: true, curriculum-id: u0})
```

6. **Retrieve Approved Curriculum**
```clarity
(contract-call? .EduDAO get-curriculum u0)
;; Returns complete curriculum data
```

## Development

### Project Structure

```
EduDAO/
├── EduDAO_contract/
│   ├── contracts/
│   │   └── EduDAO.clar          # Main smart contract
│   ├── settings/
│   │   ├── Devnet.toml          # Devnet configuration
│   │   ├── Testnet.toml         # Testnet configuration
│   │   └── Mainnet.toml         # Mainnet configuration
│   ├── Clarinet.toml            # Project configuration
│   └── tests/                   # Test files (to be added)
└── README.md                    # This file
```

### Testing

Create comprehensive tests covering:
- Educator registration and deactivation
- Proposal creation with various inputs
- Voting mechanics and restrictions
- Quorum calculations
- Proposal execution logic
- Edge cases and error conditions

Example test file structure:
```typescript
// tests/EduDAO.test.ts
describe("EduDAO", () => {
  describe("Educator Registration", () => {
    it("allows new educator registration", () => { });
    it("prevents duplicate registration", () => { });
  });

  describe("Proposal Creation", () => {
    it("creates valid proposals", () => { });
    it("prevents non-educators from creating proposals", () => { });
  });

  describe("Voting", () => {
    it("allows active educators to vote", () => { });
    it("prevents double voting", () => { });
    it("prevents voting after deadline", () => { });
  });
});
```

## Contributing

Contributions are welcome! Please consider:
- Following Clarity best practices
- Adding comprehensive tests for new features
- Documenting all public functions
- Updating this README for significant changes
- Running Clarinet check before submitting

## License

Specify your license here (e.g., MIT, Apache 2.0, GPL-3.0)

## Contact

For questions, issues, or contributions, please open an issue in the repository.

## Version History

- **1.0.0** - Initial release with core DAO functionality
  - Educator registration system
  - Proposal creation and voting
  - Quorum-based approval mechanism
  - Curriculum tracking and storage
