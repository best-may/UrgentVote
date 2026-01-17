# UrgentVote

Time-sensitive voting platform for urgent community decisions and emergency protocols featuring compressed voting windows and oracle-verified crisis legitimacy.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

UrgentVote is a Clarity smart contract built on the Stacks blockchain designed for rapid community decision-making during time-critical situations. The platform enables communities to conduct emergency votes with compressed voting windows that scale based on the urgency level of the crisis. All proposals require oracle verification to ensure crisis legitimacy before voting can proceed.

## Features

### Emergency Level System
Four distinct emergency levels with varying voting windows:
- **CRITICAL**: 1-hour voting window (~6 blocks)
- **HIGH**: 6-hour voting window (~36 blocks)
- **MEDIUM**: 24-hour voting window (~144 blocks)
- **LOW**: 72-hour voting window (~432 blocks)

### Oracle-Verified Crisis Legitimacy
- External oracle integration for crisis verification
- Proposals must be verified before voting opens
- Crisis verification records stored on-chain with timestamp and type

### Voter Management
- Registered voter system with configurable voting power
- Prevention of double voting
- Quorum requirements (20% minimum participation)

### Proposal Lifecycle
- Authorized creator system for proposal submission
- Three voting options: For, Against, Abstain
- Automated quorum checking
- Proposal execution with pass/fail determination

### Administrative Controls
- Contract ownership with transfer capability
- Protocol pause/unpause functionality
- Creator authorization management

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Block Time | ~10 minutes |
| Quorum Requirement | 20% of registered voters |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-VOTING-CLOSED | Voting period has ended or not started |
| u103 | ERR-ALREADY-VOTED | Voter has already cast a vote |
| u104 | ERR-INVALID-VOTE | Vote option is not valid |
| u105 | ERR-PROPOSAL-NOT-VERIFIED | Proposal lacks oracle verification |
| u106 | ERR-INVALID-DURATION | Duration parameter is invalid |
| u107 | ERR-ORACLE-NOT-SET | Oracle address not configured |
| u108 | ERR-CRISIS-NOT-VERIFIED | Crisis has not been verified |
| u109 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u110 | ERR-QUORUM-NOT-REACHED | Minimum participation not met |
| u111 | ERR-INVALID-EMERGENCY-LEVEL | Emergency level not recognized |

### Vote Options

| Value | Constant | Description |
|-------|----------|-------------|
| u1 | VOTE-FOR | Vote in favor of proposal |
| u2 | VOTE-AGAINST | Vote against proposal |
| u3 | VOTE-ABSTAIN | Abstain from voting |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/UrgentVote.git
cd UrgentVote
```

2. Install dependencies:
```bash
cd UrgentVote_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:
```bash
npm test
```

Or run tests with Clarinet:
```bash
clarinet test
```

## Usage

### Basic Workflow

1. **Set up the oracle**: Contract owner configures the oracle address
2. **Register voters**: Contract owner registers eligible voters
3. **Authorize creators**: Contract owner authorizes proposal creators
4. **Create proposal**: Authorized creator submits an urgent proposal
5. **Verify crisis**: Oracle verifies the crisis legitimacy
6. **Vote**: Registered voters cast their votes
7. **Execute**: After voting ends, execute the proposal to finalize results

### Example Interactions

#### Setting the Oracle (Owner Only)
```clarity
(contract-call? .UrgentVote set-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Registering a Voter (Owner Only)
```clarity
(contract-call? .UrgentVote register-voter 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE u1)
```

#### Creating an Urgent Proposal
```clarity
(contract-call? .UrgentVote create-proposal
    "Emergency Fund Release"
    "Release emergency funds for critical infrastructure repair"
    u1) ;; EMERGENCY-CRITICAL
```

#### Oracle Verifying Crisis
```clarity
(contract-call? .UrgentVote verify-crisis u1 "infrastructure-failure")
```

#### Casting a Vote
```clarity
(contract-call? .UrgentVote cast-vote u1 u1) ;; Vote FOR proposal 1
```

#### Executing a Proposal
```clarity
(contract-call? .UrgentVote execute-proposal u1)
```

### Reading Contract State

#### Get Proposal Details
```clarity
(contract-call? .UrgentVote get-proposal u1)
```

#### Check Voting Results
```clarity
(contract-call? .UrgentVote get-voting-results u1)
```

#### Get Time Remaining
```clarity
(contract-call? .UrgentVote get-time-remaining u1)
```

## Contract Functions

### Public Functions

#### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-oracle` | `(oracle principal)` | Set the oracle address for crisis verification. Owner only. |
| `register-voter` | `(voter principal, voting-power uint)` | Register a new voter with specified voting power. Owner only. |
| `authorize-creator` | `(creator principal)` | Grant proposal creation privileges to an address. Owner only. |
| `revoke-creator` | `(creator principal)` | Revoke proposal creation privileges. Owner only. |
| `pause-protocol` | None | Pause the protocol, preventing new proposals. Owner only. |
| `unpause-protocol` | None | Resume protocol operations. Owner only. |
| `transfer-ownership` | `(new-owner principal)` | Transfer contract ownership. Owner only. |

#### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `(title string-ascii 100, description string-ascii 500, emergency-level uint)` | Create a new urgent proposal. Authorized creators only. |
| `verify-crisis` | `(proposal-id uint, crisis-type string-ascii 50)` | Verify crisis legitimacy for a proposal. Oracle only. |
| `cast-vote` | `(proposal-id uint, vote uint)` | Cast a vote on a verified proposal. Registered voters only. |
| `execute-proposal` | `(proposal-id uint)` | Execute a proposal after voting ends and quorum is met. |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `(proposal-id uint)` | Proposal details or none |
| `get-vote` | `(proposal-id uint, voter principal)` | Voter's vote record or none |
| `is-registered-voter` | `(address principal)` | Boolean indicating registration status |
| `get-voter-info` | `(address principal)` | Voter registration details or none |
| `get-proposal-count` | None | Total number of proposals |
| `get-total-voters` | None | Total registered voters |
| `check-voting-open` | `(proposal-id uint)` | Boolean indicating if voting is active |
| `get-voting-results` | `(proposal-id uint)` | Vote counts and status or none |
| `get-time-remaining` | `(proposal-id uint)` | Blocks remaining or none |
| `get-crisis-verification` | `(proposal-id uint)` | Crisis verification record or none |
| `get-oracle` | None | Current oracle address or none |
| `get-owner` | None | Contract owner address |
| `is-protocol-paused` | None | Boolean indicating pause state |
| `is-creator-authorized` | `(address principal)` | Boolean indicating authorization |
| `get-emergency-level-name` | `(level uint)` | Emergency level string or none |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
cd UrgentVote_contract
clarinet console
```

2. Deploy and interact with the contract in the console.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`.

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing has been completed on testnet.

2. Configure mainnet settings in `settings/Mainnet.toml`.

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner must:

1. Set the oracle address:
```clarity
(contract-call? .UrgentVote set-oracle '<ORACLE_ADDRESS>)
```

2. Register initial voters:
```clarity
(contract-call? .UrgentVote register-voter '<VOTER_ADDRESS> u1)
```

3. Authorize proposal creators:
```clarity
(contract-call? .UrgentVote authorize-creator '<CREATOR_ADDRESS>)
```

## Security Considerations

### Access Control
- Contract ownership should be managed by a multisig or DAO for production deployments
- Oracle address selection is critical; ensure the oracle is trusted and secure
- Authorized creators should be carefully vetted

### Voting Integrity
- Double voting is prevented at the contract level
- Quorum requirements help prevent manipulation by small voter groups
- Votes are recorded with block height for auditability

### Oracle Dependency
- The contract relies on external oracle verification for crisis legitimacy
- Consider implementing multiple oracle consensus for enhanced security
- Oracle downtime could prevent proposals from being verified

### Emergency Controls
- Protocol pause functionality allows halting operations during security incidents
- Ownership transfer should be handled with extreme caution

### Recommendations
- Conduct a professional security audit before mainnet deployment
- Implement monitoring for unusual voting patterns
- Consider time-locked administrative functions for sensitive operations
- Establish clear governance procedures for oracle selection and voter registration

### Known Limitations
- Voting power is set at registration and does not dynamically adjust
- No delegation mechanism for voting power
- Proposals cannot be cancelled once created
- Oracle verification cannot be revoked once granted

## License

This project is open source. Please refer to the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue or pull request on the project repository.
