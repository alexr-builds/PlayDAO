# PlayDAO

Player-driven game modification and event governance platform enabling community voting on gameplay changes and event prioritization through participation mechanics.

## Overview

PlayDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain that empowers gaming communities to govern their gameplay experience. The platform enables players to propose, vote on, and implement game modifications, gameplay changes, and event prioritization based on community participation and engagement.

## Features

- **Participation-Based Governance**: Voting power is determined by player participation scores, ensuring active community members have greater influence
- **Multi-Type Proposals**: Support for gameplay modifications, event scheduling, and game modification proposals
- **Transparent Voting System**: On-chain voting with weighted votes based on participation metrics
- **Event Prioritization**: Community-driven event ranking through accumulated voting power
- **Time-Bound Voting**: Configurable voting periods with automatic proposal finalization
- **Participation Tracking**: Continuous monitoring of player engagement and activity
- **Administrative Controls**: Owner-managed parameters for minimum participation thresholds and voting periods

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Proposal Types

- `proposal-type-gameplay (1)`: Proposals for gameplay mechanics changes
- `proposal-type-event (2)`: Proposals for event scheduling and prioritization
- `proposal-type-modification (3)`: Proposals for game modifications

### Proposal Status

- `status-active (1)`: Proposal is open for voting
- `status-passed (2)`: Proposal passed with majority votes
- `status-rejected (3)`: Proposal rejected by majority votes
- `status-expired (4)`: Proposal voting period expired

### Default Configuration

- **Minimum Participation Score**: 10 (required to vote or create proposals)
- **Voting Period**: 1440 blocks (~10 days, assuming ~10 minute block times)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - Command-line interface for Stacks blockchain

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PlayDAO
```

2. Navigate to the contract directory:
```bash
cd PlayDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Recording Player Participation

Players must build participation scores to engage with the governance system:

```clarity
(contract-call? .PlayDAO record-participation tx-sender u5)
```

### Creating a Proposal

Players with sufficient participation scores can create proposals:

```clarity
(contract-call? .PlayDAO create-proposal
  "Increase player speed by 10%"
  "This proposal aims to make gameplay more dynamic by increasing base player movement speed"
  u1  ;; proposal-type-gameplay
)
```

### Casting a Vote

Vote on active proposals (true for yes, false for no):

```clarity
(contract-call? .PlayDAO cast-vote u1 true)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .PlayDAO finalize-proposal u1)
```

### Querying Proposal Details

```clarity
(contract-call? .PlayDAO get-proposal u1)
```

### Checking Player Participation

```clarity
(contract-call? .PlayDAO get-participation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### record-participation
Records or updates player participation scores.

**Parameters:**
- `player` (principal): The player's address
- `score-increase` (uint): Amount to increase participation score

**Returns:** `(response bool uint)`

---

#### create-proposal
Creates a new governance proposal.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed proposal description
- `proposal-type` (uint): Type of proposal (1, 2, or 3)

**Returns:** `(response uint uint)`

**Errors:**
- `err-insufficient-participation (104)`: Caller lacks minimum participation score
- `err-invalid-proposal (105)`: Invalid proposal type

---

#### cast-vote
Casts a weighted vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true for yes, false for no

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (101)`: Proposal does not exist
- `err-already-voted (102)`: User has already voted on this proposal
- `err-proposal-closed (103)`: Proposal is no longer active
- `err-insufficient-participation (104)`: Voter lacks minimum participation score

---

#### finalize-proposal
Finalizes a proposal after the voting period ends.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to finalize

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (101)`: Proposal does not exist
- `err-proposal-closed (103)`: Proposal already finalized or voting period not ended

---

#### set-min-participation
Updates the minimum participation score requirement (owner only).

**Parameters:**
- `new-min` (uint): New minimum participation score

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (100)`: Caller is not the contract owner

---

#### set-voting-period
Updates the voting period duration (owner only).

**Parameters:**
- `new-period` (uint): New voting period in blocks

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (100)`: Caller is not the contract owner

---

### Read-Only Functions

#### get-proposal
Retrieves proposal details.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(optional {...})` containing proposal data

---

#### get-participation-score
Gets a player's participation score.

**Parameters:**
- `player` (principal): Player address

**Returns:** `uint` (defaults to 0 if no participation)

---

#### get-participation-data
Gets complete participation data for a player.

**Parameters:**
- `player` (principal): Player address

**Returns:** `(optional {score: uint, last-activity: uint})`

---

#### get-vote
Retrieves vote details for a specific voter on a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter address

**Returns:** `(optional {vote-for: bool, voting-power: uint, voted-at: uint})`

---

#### get-event-priority
Gets the priority score for an event proposal.

**Parameters:**
- `proposal-id` (uint): Event proposal ID

**Returns:** `(optional uint)`

---

#### get-proposal-counter
Returns the total number of proposals created.

**Returns:** `uint`

---

#### get-min-participation
Returns the current minimum participation requirement.

**Returns:** `uint`

---

#### get-voting-period
Returns the current voting period in blocks.

**Returns:** `uint`

---

#### is-proposal-active
Checks if a proposal is currently active and accepting votes.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `bool`

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Using Stacks CLI

1. Build the contract:
```bash
clarinet check
```

2. Deploy using Stacks CLI:
```bash
stacks deploy PlayDAO_contract/contracts/PlayDAO.clar \
  --network testnet \
  --contract-name PlayDAO
```

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set appropriate minimum participation threshold:
```clarity
(contract-call? .PlayDAO set-min-participation u10)
```

2. Configure voting period based on governance needs:
```clarity
(contract-call? .PlayDAO set-voting-period u1440)
```

## Security Notes

### Access Control

- **Owner Functions**: `set-min-participation` and `set-voting-period` are restricted to the contract deployer
- **Participation Requirements**: Both proposal creation and voting require minimum participation scores
- **One Vote Per Proposal**: Users cannot vote multiple times on the same proposal

### Voting Integrity

- **Weighted Voting**: Votes are weighted by participation score, preventing Sybil attacks through low-engagement accounts
- **Time-Locked Proposals**: Proposals have defined voting periods and cannot be modified after creation
- **Immutable Votes**: Once cast, votes cannot be changed or withdrawn

### Best Practices

1. **Participation Tracking**: Ensure participation scores are recorded through legitimate game activity
2. **Proposal Review**: Review proposals carefully before voting; votes are irreversible
3. **Monitoring**: Regularly monitor proposal status and finalize completed proposals
4. **Parameter Tuning**: Adjust minimum participation and voting periods based on community size and activity

### Known Limitations

- No proposal cancellation mechanism after creation
- Participation scores can only increase, never decrease
- Event priority scores do not decay over time
- No built-in delegation or proxy voting mechanism

### Audit Recommendations

Before mainnet deployment:
- Conduct comprehensive security audit
- Perform extensive testing with various participation levels
- Test edge cases for voting period boundaries
- Verify proposal finalization logic under different vote distributions
- Review gas costs for large-scale voting scenarios

## Contributing

Contributions are welcome! Please ensure:
- All code follows Clarity best practices
- New features include comprehensive tests
- Documentation is updated accordingly
- Security implications are considered and documented

## License

[Specify license here]

## Support

For questions, issues, or contributions, please [create an issue](link-to-issues) or contact the development team.

## Roadmap

Potential future enhancements:
- Proposal amendment mechanisms
- Vote delegation system
- Participation score decay for inactive players
- Multi-signature proposal execution
- Integration with game state verification
- Advanced event scheduling algorithms
- Reputation-based participation bonuses
