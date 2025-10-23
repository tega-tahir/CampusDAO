# CampusDAO

Academic governance layer for institutional decision consensus

## Overview

CampusDAO is a decentralized governance system built on the Stacks blockchain using Clarity smart contracts. It enables academic institutions to manage democratic decision-making processes through a transparent, on-chain voting mechanism. Members can create proposals, cast votes based on their voting power, and execute decisions once consensus is reached.

## Features

- **Member Management**: Add and manage DAO members with customizable voting power
- **Proposal System**: Create and track governance proposals with detailed descriptions
- **Democratic Voting**: Time-bound voting periods with weighted votes based on member power
- **Quorum Requirements**: 40% quorum threshold ensures adequate participation
- **Transparent Execution**: Proposals are executed on-chain after the voting period concludes
- **Vote Tracking**: Complete audit trail of all votes and proposal outcomes
- **Status Monitoring**: Real-time query capabilities for proposal and member status

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Governance Parameters
- **Voting Period**: 1,008 blocks (approximately 1 week with 10-minute block times)
- **Quorum Requirement**: 40% of total voting power
- **Vote Weight**: Based on individual member voting power

### Data Structures

**Members**
```clarity
{
  voting-power: uint,
  joined-at: uint,
  is-active: bool
}
```

**Proposals**
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  created-at: uint,
  voting-ends-at: uint,
  votes-for: uint,
  votes-against: uint,
  executed: bool,
  passed: bool
}
```

**Votes**
```clarity
{
  vote-for: bool,
  voting-power: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Node.js](https://nodejs.org/) (v18 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CampusDAO
```

2. Install dependencies:
```bash
cd CampusDAO_contract
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Adding Members

Only the contract owner can add new members to the DAO:

```clarity
(contract-call? .CampusDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

Parameters:
- `new-member`: Principal address of the new member
- `voting-power`: Voting weight assigned to the member (typically u1)

### Creating a Proposal

Any active member can create a proposal:

```clarity
(contract-call? .CampusDAO create-proposal
  "Increase Research Funding"
  "Proposal to allocate additional resources to the Computer Science department research initiatives for Q2 2024")
```

Parameters:
- `title`: Short title (max 100 characters)
- `description`: Detailed description (max 500 characters)

Returns: Proposal ID

### Voting on a Proposal

Members can vote during the active voting period:

```clarity
(contract-call? .CampusDAO vote u1 true)
```

Parameters:
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: `true` for yes, `false` for no

### Executing a Proposal

After the voting period ends, anyone can execute the proposal:

```clarity
(contract-call? .CampusDAO execute-proposal u1)
```

The proposal will only pass if:
1. The voting period has ended
2. Quorum requirements are met (40% participation)
3. More votes are cast in favor than against

### Querying Information

**Get Member Details**
```clarity
(contract-call? .CampusDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get Proposal Information**
```clarity
(contract-call? .CampusDAO get-proposal u1)
```

**Get Proposal Status**
```clarity
(contract-call? .CampusDAO get-proposal-status u1)
```

**Check Voting Status**
```clarity
(contract-call? .CampusDAO is-voting-active u1)
```

**Get Vote Details**
```clarity
(contract-call? .CampusDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get Statistics**
```clarity
(contract-call? .CampusDAO get-proposal-count)
(contract-call? .CampusDAO get-member-count)
```

## Contract Functions Documentation

### Public Functions

#### add-member
**Access**: Contract owner only

Adds a new member to the DAO with specified voting power.

**Parameters**:
- `new-member` (principal): Address of the new member
- `voting-power` (uint): Voting weight for the member

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only` (u100): Caller is not the contract owner
- `err-already-member` (u102): Address is already a member

#### deactivate-member
**Access**: Contract owner only

Deactivates a member, removing their ability to vote.

**Parameters**:
- `member` (principal): Address of the member to deactivate

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only` (u100): Caller is not the contract owner
- `err-not-member` (u101): Address is not a member

#### create-proposal
**Access**: Active members only

Creates a new governance proposal.

**Parameters**:
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Proposal description

**Returns**: `(ok proposal-id)` with the new proposal ID

**Errors**:
- `err-not-member` (u101): Caller is not an active member

#### vote
**Access**: Active members only

Casts a vote on an active proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal
- `vote-for` (bool): true for yes, false for no

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-member` (u101): Caller is not an active member
- `err-proposal-not-found` (u103): Proposal does not exist
- `err-already-voted` (u104): Member has already voted on this proposal
- `err-voting-ended` (u105): Voting period has ended
- `err-insufficient-votes` (u109): Member has no voting power

#### execute-proposal
**Access**: Public

Executes a proposal after the voting period ends.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to execute

**Returns**: `(ok passed)` where `passed` is true if proposal passed

**Errors**:
- `err-proposal-not-found` (u103): Proposal does not exist
- `err-voting-active` (u106): Voting period is still active
- `err-already-executed` (u108): Proposal has already been executed
- `err-insufficient-votes` (u109): Quorum not met

### Read-Only Functions

#### get-member
Returns member information for a given principal.

**Parameters**: `account` (principal)

**Returns**: `(ok (optional member-data))`

#### get-proposal
Returns proposal information for a given proposal ID.

**Parameters**: `proposal-id` (uint)

**Returns**: `(ok (optional proposal-data))`

#### get-vote
Returns vote information for a specific proposal and voter.

**Parameters**: `proposal-id` (uint), `voter` (principal)

**Returns**: `(ok (optional vote-data))`

#### get-proposal-count
Returns the total number of proposals created.

**Returns**: `(ok uint)`

#### get-member-count
Returns the total number of active members.

**Returns**: `(ok uint)`

#### is-voting-active
Checks if voting is still active for a proposal.

**Parameters**: `proposal-id` (uint)

**Returns**: `(ok bool)` or error

#### get-proposal-status
Returns comprehensive status information for a proposal.

**Parameters**: `proposal-id` (uint)

**Returns**:
```clarity
(ok {
  is-active: bool,
  has-quorum: bool,
  is-passing: bool,
  executed: bool,
  passed: bool
})
```

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd CampusDAO_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Audit the contract thoroughly before deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Warning**: Mainnet deployments are irreversible. Ensure thorough testing on devnet and testnet before deploying to mainnet.

## Security Notes

### Access Controls
- **Owner Privileges**: Only the contract owner can add or deactivate members. Ensure the owner principal is secured and controlled by a trusted entity or multi-signature wallet.
- **Member Verification**: All voting and proposal creation functions verify active membership status.

### Voting Integrity
- **Single Vote Per Member**: The contract enforces one vote per member per proposal through the votes map.
- **Time-Bound Voting**: Proposals have fixed voting periods that cannot be extended, preventing manipulation.
- **Immutable Votes**: Once cast, votes cannot be changed or removed.

### Proposal Execution
- **Quorum Protection**: Proposals require 40% participation to be executable, preventing low-turnout decisions.
- **Single Execution**: Each proposal can only be executed once, preventing replay attacks.
- **Post-Voting Execution**: Proposals can only be executed after the voting period ends.

### Known Limitations
1. **Centralized Membership**: Initial member management is centralized to the contract owner. Consider implementing a proposal-based membership system for full decentralization.
2. **Fixed Voting Power**: Member voting power cannot be updated after assignment without deactivation and re-addition.
3. **No Vote Delegation**: Members cannot delegate their voting power to other members.
4. **Simple Majority**: Proposals pass with simple majority (>50%) among votes cast, which may not suit all governance scenarios.

### Best Practices
- Regularly audit member lists and remove inactive members
- Use descriptive proposal titles and detailed descriptions
- Allow sufficient time for all members to participate in voting
- Consider implementing emergency procedures for time-sensitive decisions
- Monitor proposal execution and maintain records of outcomes
- Implement multi-signature control for the contract owner role

### Audit Status
This contract has not been formally audited. It is recommended to conduct a professional security audit before deploying to mainnet with significant governance authority.

## Testing

Run the test suite:
```bash
cd CampusDAO_contract
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Project Structure

```
CampusDAO/
├── README.md
└── CampusDAO_contract/
    ├── contracts/
    │   └── CampusDAO.clar          # Main contract
    ├── settings/
    │   ├── Devnet.toml             # Local development config
    │   ├── Testnet.toml            # Testnet config
    │   └── Mainnet.toml            # Mainnet config
    ├── tests/                      # Test files
    ├── Clarinet.toml               # Clarinet configuration
    ├── package.json                # Node dependencies
    └── tsconfig.json               # TypeScript configuration
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
