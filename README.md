# BudgetVote

BudgetVote is a decentralized voting system smart contract for participatory budgeting that enables communities to democratically allocate resources through transparent proposal creation and voting mechanisms.

## 🚀 Features

- **Proposal Creation**: Community members can create detailed budget proposals with title, description, and requested amount
- **Democratic Voting**: Weighted voting system based on community membership or token holdings
- **Time-bound Voting**: Configurable voting periods (~24 hours by default) to ensure timely decision-making
- **Automatic Finalization**: Proposals are automatically finalized after the voting period ends
- **Status Tracking**: Real-time tracking of proposal status (active, approved, rejected, executed)
- **Execution Management**: Contract owner can execute approved proposals
- **Voting Power Management**: Flexible system for assigning voting weights to community members
- **Anti-Double Voting**: Built-in protection against multiple votes from the same user
- **Budget Constraints**: Proposals cannot exceed the total available budget

## 🛠 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK
- **Default Voting Period**: 144 blocks (~24 hours)
- **Minimum Approval Votes**: 10 votes
- **Title Limit**: 100 characters
- **Description Limit**: 500 characters

## 📦 Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BudgetVote
```

2. Navigate to the contract directory and install dependencies:
```bash
cd BudgetVote_contract
npm install
```

3. Run tests to verify installation:
```bash
npm test
```

## 🎯 Usage Examples

### Initialize the Contract

The contract owner must first initialize the contract with a total budget:

```clarity
(contract-call? .BudgetVote initialize u1000000) ;; Set budget to 1,000,000 microSTX
```

### Set Voting Power

The contract owner can assign voting power to community members:

```clarity
(contract-call? .BudgetVote set-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u5)
```

### Create a Proposal

Any user can create a budget proposal:

```clarity
(contract-call? .BudgetVote create-proposal 
  "Community Park Renovation" 
  "Renovate the main community park with new playground equipment, benches, and landscaping improvements." 
  u50000)
```

### Vote for a Proposal

Community members can vote for active proposals:

```clarity
(contract-call? .BudgetVote vote-for-proposal u1)
```

### Finalize a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .BudgetVote finalize-proposal u1)
```

### Execute an Approved Proposal

The contract owner can execute approved proposals:

```clarity
(contract-call? .BudgetVote execute-proposal u1)
```

## 📚 Contract Functions Documentation

### Public Functions

#### `initialize (budget uint)`
- **Description**: Initialize the contract with total available budget
- **Access**: Contract owner only
- **Parameters**: 
  - `budget`: Total budget in microSTX
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED` (u100)

#### `set-voting-power (user principal) (power uint)`
- **Description**: Set voting power for a specific user
- **Access**: Contract owner only
- **Parameters**:
  - `user`: Principal address of the user
  - `power`: Voting weight (uint)
- **Returns**: `(ok true)` on success
- **Errors**: `ERR_UNAUTHORIZED` (u100)

#### `create-proposal (title string-ascii-100) (description string-ascii-500) (amount uint)`
- **Description**: Create a new budget proposal
- **Access**: Any user
- **Parameters**:
  - `title`: Proposal title (max 100 characters)
  - `description`: Detailed description (max 500 characters)
  - `amount`: Requested budget amount
- **Returns**: `(ok proposal-id)` with the new proposal ID
- **Errors**: 
  - `ERR_INVALID_AMOUNT` (u106)
  - `ERR_INSUFFICIENT_BALANCE` (u104)

#### `vote-for-proposal (proposal-id uint)`
- **Description**: Cast a vote for a specific proposal
- **Access**: Any user with voting power
- **Parameters**: 
  - `proposal-id`: ID of the proposal to vote for
- **Returns**: `(ok voting-power-used)` 
- **Errors**:
  - `ERR_PROPOSAL_NOT_FOUND` (u101)
  - `ERR_VOTING_CLOSED` (u102)
  - `ERR_ALREADY_VOTED` (u103)

#### `finalize-proposal (proposal-id uint)`
- **Description**: Finalize a proposal after voting period ends
- **Access**: Any user
- **Parameters**: 
  - `proposal-id`: ID of the proposal to finalize
- **Returns**: `(ok "approved" | "rejected")`
- **Errors**:
  - `ERR_PROPOSAL_NOT_FOUND` (u101)
  - `ERR_VOTING_CLOSED` (u102)

#### `execute-proposal (proposal-id uint)`
- **Description**: Execute an approved proposal
- **Access**: Contract owner only
- **Parameters**: 
  - `proposal-id`: ID of the approved proposal
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED` (u100)
  - `ERR_PROPOSAL_NOT_FOUND` (u101)
  - `ERR_VOTING_CLOSED` (u102)

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
Returns complete proposal details including votes and status.

#### `get-proposal-count`
Returns the total number of proposals created.

#### `get-total-budget`
Returns the total budget available for proposals.

#### `get-voting-period`
Returns the current voting period in blocks.

#### `has-voted (proposal-id uint) (user principal)`
Checks if a user has already voted for a specific proposal.

#### `get-voting-power (user principal)`
Returns the voting power of a specific user (defaults to 1).

#### `get-proposal-status (proposal-id uint)`
Returns the current status of a proposal.

#### `is-voting-open (proposal-id uint)`
Checks if voting is still open for a specific proposal.

## 🚀 Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`
2. Ensure you have sufficient STX for deployment
3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Steps

1. Initialize the contract with your desired budget
2. Set voting power for initial community members
3. Announce the contract address to your community

## 🔒 Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to initialize budget, set voting power, and execute proposals
- **Community Members**: Can create proposals and vote based on their assigned voting power
- **Default Voting Power**: Users without explicitly set voting power default to 1 vote

### Security Considerations
- **Single Vote Enforcement**: Each user can only vote once per proposal
- **Time-bound Voting**: Voting periods prevent indefinite proposal states
- **Budget Validation**: Proposals cannot exceed available budget
- **Status Transitions**: Proposals follow a strict state machine (active → approved/rejected → executed)

### Known Limitations
- **Token Integration**: Current implementation doesn't include actual STX transfers (commented out in `execute-proposal`)
- **Voting Power Assignment**: Requires manual assignment by contract owner
- **Fixed Approval Threshold**: Minimum of 10 votes required for approval

### Best Practices
- Regularly monitor proposal creation and voting activity
- Implement additional governance mechanisms for voting power assignment
- Consider implementing token-based voting power for fully decentralized operation
- Audit the contract thoroughly before mainnet deployment

## 🧪 Testing

Run the test suite:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

## 📄 License

This project is licensed under the ISC License.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

For questions and support, please open an issue in the repository or contact the development team.

---

*Built with ❤️ for decentralized communities on the Stacks blockchain*