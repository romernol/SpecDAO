# SpecDAO

Professional voting protocol for technical specification adoption and industry best practice standardization via stake-weighted consensus mechanisms.

## Overview

SpecDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain that enables communities to vote on technical specifications and industry standards through a stake-weighted governance model. The protocol allows stakeholders to propose, vote on, and ratify technical specifications in a transparent and decentralized manner.

## Features

- **Stake-Weighted Voting**: Voting power is proportional to the amount of STX tokens staked
- **Proposal Management**: Create and manage technical specification proposals with metadata and external references
- **Minimum Stake Requirements**: Prevents spam by requiring 1,000 STX minimum stake to create proposals
- **Time-Bound Voting Periods**: Fixed 14-day voting windows (2,016 blocks) for all proposals
- **Quorum Enforcement**: Configurable minimum participation threshold (default 20%)
- **Double-Vote Protection**: Ensures each address can only vote once per proposal
- **Automatic Execution**: Proposals are finalized after voting period ends with transparent pass/fail status
- **Stake Management**: Users can stake and unstake STX tokens to adjust voting power

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Minimum Proposal Stake**: 1,000 STX (1,000,000,000 micro-STX)
- **Voting Period**: 2,016 blocks (~14 days at 10 minutes per block)
- **Default Quorum**: 20% of total staked tokens
- **Epoch**: Latest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for interaction with deployed contracts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SpecDAO
```

2. Navigate to the contract directory:
```bash
cd SpecDAO_contract
```

3. Install dependencies (if using TypeScript/JavaScript tooling):
```bash
npm install
```

4. Verify the contract setup:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Staking Tokens

To participate in governance, users must first stake STX tokens:

```clarity
(contract-call? .SpecDAO stake-tokens u10000000000)
```
This stakes 10,000 STX tokens, granting voting power.

### Creating a Proposal

Users with at least 1,000 STX staked can create proposals:

```clarity
(contract-call? .SpecDAO create-proposal
    "EIP-2981 NFT Royalty Standard"
    "Proposal to adopt EIP-2981 as the standard for NFT royalties across all marketplace integrations"
    "https://eips.ethereum.org/EIPS/eip-2981"
)
```

### Casting a Vote

Vote on an active proposal using your staked tokens:

```clarity
;; Vote in favor (true) of proposal #1
(contract-call? .SpecDAO cast-vote u1 true)

;; Vote against (false) proposal #2
(contract-call? .SpecDAO cast-vote u2 false)
```

### Executing a Proposal

After the voting period ends, anyone can execute the proposal to finalize results:

```clarity
(contract-call? .SpecDAO execute-proposal u1)
```

### Unstaking Tokens

Withdraw staked tokens (reduces voting power):

```clarity
(contract-call? .SpecDAO unstake-tokens u5000000000)
```
This unstakes 5,000 STX tokens.

### Querying Proposal Information

```clarity
;; Get full proposal details
(contract-call? .SpecDAO get-proposal u1)

;; Get proposal results
(contract-call? .SpecDAO get-proposal-results u1)

;; Check if proposal is active
(contract-call? .SpecDAO is-proposal-active u1)

;; Get user's stake
(contract-call? .SpecDAO get-user-stake 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `stake-tokens`
```clarity
(stake-tokens (amount uint))
```
Stakes STX tokens to gain voting power.
- **Parameters**: `amount` - Amount of STX to stake (in micro-STX)
- **Returns**: `(ok bool)` on success
- **Errors**: `err-invalid-params` if amount is 0

#### `unstake-tokens`
```clarity
(unstake-tokens (amount uint))
```
Unstakes STX tokens, reducing voting power.
- **Parameters**: `amount` - Amount of STX to unstake (in micro-STX)
- **Returns**: `(ok bool)` on success
- **Errors**: `err-insufficient-stake`, `err-invalid-params`

#### `create-proposal`
```clarity
(create-proposal (title (string-ascii 100))
                 (description (string-ascii 500))
                 (spec-url (string-ascii 200)))
```
Creates a new specification proposal.
- **Parameters**:
  - `title` - Proposal title (max 100 characters)
  - `description` - Detailed description (max 500 characters)
  - `spec-url` - URL to full specification document (max 200 characters)
- **Returns**: `(ok uint)` - The new proposal ID
- **Errors**: `err-insufficient-stake` if proposer has less than 1,000 STX staked

#### `cast-vote`
```clarity
(cast-vote (proposal-id uint) (vote-for bool))
```
Casts a stake-weighted vote on a proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal to vote on
  - `vote-for` - `true` to vote in favor, `false` to vote against
- **Returns**: `(ok bool)` on success
- **Errors**: `err-not-found`, `err-insufficient-stake`, `err-already-voted`, `err-voting-closed`

#### `execute-proposal`
```clarity
(execute-proposal (proposal-id uint))
```
Finalizes a proposal after the voting period ends.
- **Parameters**: `proposal-id` - ID of the proposal to execute
- **Returns**: `(ok bool)` - `true` if proposal passed, `false` if it failed
- **Errors**: `err-not-found`, `err-voting-active`, `err-already-exists` (if already executed)

#### `set-min-quorum`
```clarity
(set-min-quorum (new-quorum uint))
```
Admin function to update the minimum quorum percentage.
- **Parameters**: `new-quorum` - New quorum percentage (0-100)
- **Returns**: `(ok bool)` on success
- **Errors**: `err-owner-only`, `err-invalid-params`
- **Note**: Only contract owner can call this function

### Read-Only Functions

#### `get-proposal`
```clarity
(get-proposal (proposal-id uint))
```
Retrieves complete proposal details.
- **Returns**: Full proposal data structure or `none`

#### `get-vote`
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Retrieves vote information for a specific voter and proposal.
- **Returns**: Vote data structure or `none`

#### `get-user-stake`
```clarity
(get-user-stake (user principal))
```
Returns the current staked amount for a user.
- **Returns**: `uint` - Staked amount in micro-STX

#### `get-proposal-count`
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.
- **Returns**: `(ok uint)` - Total proposal count

#### `get-min-quorum`
```clarity
(get-min-quorum)
```
Returns the current minimum quorum percentage.
- **Returns**: `(ok uint)` - Quorum percentage

#### `is-proposal-active`
```clarity
(is-proposal-active (proposal-id uint))
```
Checks if a proposal is currently in its voting period.
- **Returns**: `bool` - `true` if voting is active

#### `get-proposal-results`
```clarity
(get-proposal-results (proposal-id uint))
```
Returns voting results for a proposal.
- **Returns**: `(ok {votes-for, votes-against, total-stake, executed, passed})` or error

## Deployment Guide

### Devnet Deployment

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test all functionality on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify the contract on the [Stacks Explorer](https://explorer.stacks.co/)

## Proposal Lifecycle

1. **Creation**: User with minimum stake creates a proposal with title, description, and spec URL
2. **Voting Period**: 2,016 blocks (~14 days) for community to cast votes
3. **Vote Casting**: Staked users vote for or against, with voting power equal to their stake
4. **Execution**: After voting period ends, anyone can call execute to finalize results
5. **Result**: Proposal passes if:
   - More votes for than against
   - Total votes meet minimum quorum (20% of all staked tokens by default)

## Security Notes

### Key Security Features

- **Stake Locking**: Tokens are locked in the contract during staking, ensuring commitment
- **Vote Immutability**: Votes cannot be changed once cast, preventing manipulation
- **Time-Bound Voting**: Clear start and end blocks prevent indefinite voting periods
- **Quorum Requirements**: Prevents low-participation proposals from passing
- **Owner Controls**: Limited to non-critical parameters (quorum adjustment only)

### Best Practices

1. **Stake Management**: Only stake tokens you're willing to lock for the voting period
2. **Proposal Review**: Thoroughly review proposals and specification URLs before voting
3. **Voting Timing**: Vote early enough to avoid missing the deadline
4. **Quorum Awareness**: Understand that proposals need sufficient participation to pass
5. **Gas Costs**: Account for transaction fees when staking, voting, and unstaking

### Known Limitations

- **Total Stake Calculation**: The `get-total-staked` function uses a placeholder value. In production, this should track actual total stakes via a data variable updated on stake/unstake operations
- **No Vote Delegation**: Users cannot delegate their voting power to others
- **No Vote Changes**: Once cast, votes are final and cannot be modified
- **Fixed Voting Period**: All proposals have the same 14-day voting period (not customizable per proposal)

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Extensive testnet testing with real users
- Implement proper total stake tracking mechanism
- Add emergency pause functionality for critical issues
- Consider implementing proposal categories or tags
- Add events/logging for better off-chain tracking

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Proposal or resource not found |
| u102 | err-already-exists | Resource already exists (e.g., already executed) |
| u103 | err-voting-closed | Voting period has ended or not started |
| u104 | err-voting-active | Voting period still active (cannot execute) |
| u105 | err-already-voted | User has already voted on this proposal |
| u106 | err-insufficient-stake | Insufficient staked tokens |
| u107 | err-invalid-params | Invalid parameters provided |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and development purposes. Review and modify according to your specific needs and legal requirements.

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/overview)
- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
- [Hiro Platform](https://www.hiro.so/)

## Support

For questions and support:
- Review the contract code in `SpecDAO_contract/contracts/SpecDAO.clar`
- Check existing proposals and votes using read-only functions
- Test interactions on devnet before using testnet/mainnet
- Review error codes in the documentation above

---

Built with Clarity on Stacks blockchain for decentralized technical governance.
