# CommunityModerator

A smart contract for managing community moderator reputation and tracking moderation effectiveness on the Stacks blockchain. This contract provides a decentralized system for evaluating and scoring community moderators based on their actions and community feedback.

## Overview

CommunityModerator is an address reputation system that enables communities to track and evaluate the effectiveness of their moderators. The contract maintains reputation scores based on moderation actions, community feedback, and action outcomes, creating a transparent and accountable moderation system.

## Features

- **Moderator Registration**: Community members can register as moderators with an initial reputation score
- **Action Tracking**: All moderation actions are recorded on-chain with timestamps and targets
- **Community Feedback**: Community members can rate moderation actions on a 1-5 scale
- **Reputation Management**: Dynamic reputation scoring based on action success rates and community feedback
- **Access Control**: Reputation thresholds determine moderator eligibility
- **Administrative Controls**: Contract owner can manage moderator status and contract state
- **Success Rate Tracking**: Calculate and retrieve moderator performance metrics

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Name**: CommunityModerator
- **Version**: 1.0.0

### Key Constants

- **Initial Reputation Score**: 100 points
- **Minimum Moderator Threshold**: 50 points
- **Reputation Range**: 0-1000 points
- **Feedback Rating Scale**: 1-5 points

### Data Structures

#### Moderator Reputation
```clarity
{
  reputation-score: uint,      // Current reputation (0-1000)
  total-actions: uint,         // Total moderation actions taken
  successful-actions: uint,    // Actions that were upheld
  failed-actions: uint,        // Actions that were overturned
  last-action-block: uint,     // Block height of last action
  is-active: bool,             // Active status
  registration-block: uint     // Registration block height
}
```

#### Moderation Actions
```clarity
{
  moderator: principal,        // Address of the moderator
  target: principal,           // Target of the moderation action
  action-type: string-ascii,   // Type of action (e.g., "warn", "ban")
  block-height: uint,          // When the action was taken
  community-rating: uint,      // Average community rating (optional)
  is-upheld: bool             // Whether action was upheld (optional)
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development toolkit
- [Node.js](https://nodejs.org/) (v16 or higher)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CommunityModerator
```

2. Navigate to the contract directory:
```bash
cd CommunityModerator_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Register as a Moderator

```clarity
(contract-call? .CommunityModerator register-moderator)
```

### Record a Moderation Action

```clarity
(contract-call? .CommunityModerator record-moderation-action
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE  ;; target address
  "warning")                                     ;; action type
```

### Submit Community Feedback

```clarity
(contract-call? .CommunityModerator submit-feedback
  u1    ;; action ID
  u4)   ;; rating (1-5)
```

### Check Moderator Status

```clarity
(contract-call? .CommunityModerator is-active-moderator
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

### Get Moderator Reputation

```clarity
(contract-call? .CommunityModerator get-moderator-reputation
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Contract Functions

### Public Functions

#### `register-moderator()`
Registers the transaction sender as a moderator with initial reputation score.

**Returns**: `(response bool uint)`
**Errors**:
- `u102`: Already registered
- `u104`: Contract disabled

#### `record-moderation-action(target principal, action-type string-ascii)`
Records a new moderation action performed by the caller.

**Parameters**:
- `target`: Principal address being moderated
- `action-type`: Type of moderation action (max 20 characters)

**Returns**: `(response uint uint)` - Action ID on success
**Errors**:
- `u101`: Moderator not found
- `u104`: Unauthorized (inactive moderator or contract disabled)
- `u105`: Insufficient reputation

#### `submit-feedback(action-id uint, rating uint)`
Allows community members to rate a moderation action.

**Parameters**:
- `action-id`: ID of the action to rate
- `rating`: Rating from 1-5

**Returns**: `(response bool uint)`
**Errors**:
- `u101`: Action not found
- `u102`: Already provided feedback
- `u103`: Invalid rating
- `u104`: Unauthorized (self-rating or contract disabled)

#### `update-reputation(action-id uint, is-upheld bool)`
Updates moderator reputation based on action outcome (owner only).

**Parameters**:
- `action-id`: ID of the action
- `is-upheld`: Whether the action was upheld

**Returns**: `(response uint uint)` - New reputation score
**Errors**:
- `u100`: Owner only
- `u101`: Action not found
- `u102`: Already processed

#### `toggle-contract(enabled bool)`
Enables or disables the contract (owner only).

#### `set-moderator-status(moderator principal, is-active bool)`
Sets moderator active status (owner only).

### Read-Only Functions

#### `get-moderator-reputation(moderator principal)`
Returns complete reputation data for a moderator.

#### `get-moderation-action(action-id uint)`
Returns details of a specific moderation action.

#### `get-community-feedback(action-id uint, reviewer principal)`
Returns feedback given by a specific reviewer for an action.

#### `is-active-moderator(moderator principal)`
Checks if an address is an active moderator with sufficient reputation.

#### `get-moderator-success-rate(moderator principal)`
Calculates the success rate percentage for a moderator.

#### `get-contract-stats()`
Returns overall contract statistics including total moderators and next action ID.

#### `is-contract-enabled()`
Returns whether the contract is currently enabled.

## Deployment

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract CommunityModerator
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Control
- Contract owner has administrative privileges for reputation updates and moderator management
- Only registered moderators with sufficient reputation can record actions
- Community members cannot rate their own actions or actions by others multiple times

### Reputation Management
- Reputation scores are bounded between 0-1000 to prevent overflow/underflow
- Minimum reputation threshold (50) prevents low-reputation users from moderating
- Reputation changes are calculated deterministically based on action outcomes

### Data Integrity
- All actions are recorded with block heights for auditability
- Action outcomes can only be set once to prevent manipulation
- Community feedback is immutable once submitted

### Known Limitations
- Contract owner has significant control over reputation updates
- No mechanism for appealing reputation changes
- Community feedback system relies on honest participation
- No slashing mechanism for malicious behavior

## Error Codes

| Code | Description |
|------|-------------|
| 100  | Owner only operation |
| 101  | Resource not found |
| 102  | Resource already exists |
| 103  | Invalid score/rating |
| 104  | Unauthorized operation |
| 105  | Insufficient reputation |

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please open an issue on the project repository.