A blockchain-based platform enabling peer-to-peer skill exchange through verified time-based accounting. Users can offer their expertise, request help from others, and maintain balanced reciprocal relationships through a time credit system.

## Overview

This smart contract facilitates a decentralized skill-sharing economy where:
- Members register their skills and hourly rates in time credits
- Time credits represent hours of work committed or owed
- Each skill exchange is recorded with verification requirements
- Participants build reputation through completed exchanges
- The system tracks both individual and community-wide statistics

## Core Features

### Skill Registration
- Register multiple skills with hourly credit rates
- Set availability status per skill
- Update skill information and pricing
- Deactivate skills when unavailable

### Exchange Management
- Create skill swap requests with duration and description
- Match with available skill providers
- Record time spent on each exchange
- Mutual verification system for quality assurance
- Automatic credit transfers upon completion

### Credit System
- Earn credits by providing skills
- Spend credits to receive help
- Track credit balance in real-time
- View transaction history
- Community-wide credit circulation metrics

### Reputation & Verification
- Accumulate verification count for completed swaps
- Track total hours contributed and received
- Public reputation scores visible to all members
- Dispute resolution through verification requirements

## Contract Functions

### User Management
- `register-member` - Join the skill swap network
- `update-profile` - Modify member information
- `get-member-info` - View member details and stats

### Skill Management
- `add-skill` - Register a new skill offering
- `update-skill-rate` - Adjust credit rate for a skill
- `toggle-skill-availability` - Enable/disable skill offering
- `get-member-skills` - List all skills for a member

### Exchange Operations
- `create-exchange-request` - Initiate a skill swap
- `accept-exchange` - Agree to provide requested skill
- `complete-exchange` - Mark exchange as finished
- `verify-exchange` - Confirm quality and completion
- `cancel-exchange` - Terminate an unstarted exchange

### Query Functions
- `get-exchange-details` - View specific exchange information
- `get-member-balance` - Check credit balance
- `get-member-stats` - View reputation and activity metrics
- `get-total-exchanges` - Network-wide exchange count
- `calculate-credit-cost` - Estimate cost for duration

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Running Tests

```bash
npm test
```

## Technical Specifications

- Language: Clarity
- Blockchain: Stacks
- Token Type: Time-based credits (fungible)
- Verification: Mutual confirmation required

## Security Considerations

- Only exchange participants can modify their exchanges
- Credits transfer only after mutual verification
- Balance checks prevent negative credit scenarios
- Immutable exchange history for transparency

## Future Enhancements

- Skill categories and search functionality
- Rating system beyond verification counts
- Time-locked credits for advance booking
- Multi-party skill exchanges
- Integration with calendar systems

## License

MIT License
