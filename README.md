🏛️ README — Decentralized Holiday Registry (Stacks Smart Contract)

Overview

The Decentralized Holiday Registry is an on-chain governance system that enables communities to propose, vote on, and register new cultural holidays directly on the Stacks blockchain.
It ensures transparency, fairness, and immutability — once a holiday is approved through community voting, it becomes a permanent record on-chain.

🎯 Core Features

Propose New Holidays:
Any community member can propose a new holiday by providing a name, description, and date (MM-DD format).

Vote on Proposals:
Community members can cast votes for or against each proposal during an active voting period.

Automatic Holiday Registration:
After the voting period ends, approved proposals (meeting the required vote threshold) can be executed to register the holiday permanently.

Immutable and Transparent Records:
All proposals, votes, and approved holidays are stored immutably on the blockchain for anyone to verify.

Duplicate Prevention:
Each holiday name can only exist once — duplicate proposals for the same holiday name are prevented.

⚙️ Constants
Constant	Description	Default Value
contract-owner	The deployer of the contract	tx-sender
min-votes-required	Minimum votes required for a proposal to be approved	u10
voting-period	Duration (in blocks) during which voting is active (~1 week)	u1008
🧩 Data Structures
Map / Var	Description
proposals	Stores all holiday proposals with voting info
holidays	Stores registered (approved) holidays
votes	Tracks who voted and how
holiday-names	Prevents duplicate holiday names
next-proposal-id	Auto-incrementing counter for proposals
next-holiday-id	Auto-incrementing counter for holidays
🪶 Public Functions
1. (propose-holiday (name string-ascii) (description string-utf8) (date string-ascii))

Creates a new holiday proposal.

Validates input, ensures name uniqueness.

Returns the assigned proposal ID.

Errors:
err-invalid-input, err-already-exists

2. (vote-on-proposal (proposal-id uint) (vote-for bool))

Allows a user to vote for or against a proposal during the active voting period.

Each user can only vote once per proposal.

Errors:
err-not-found, err-already-voted, err-proposal-not-active

3. (execute-proposal (proposal-id uint))

Registers a holiday if the proposal has met all voting conditions:

Voting period has ended

Not already executed

Reached min-votes-required

More votes for than against

Creates a new record in the holidays map.

Errors:
err-proposal-not-active, err-insufficient-votes

🔍 Read-Only Functions
Function	Description
(get-proposal proposal-id)	Fetch proposal details
(get-holiday holiday-id)	Fetch registered holiday details
(get-vote proposal-id voter)	Check how a user voted
(get-total-proposals)	Get total number of proposals submitted
(get-total-holidays)	Get total number of approved holidays
(is-proposal-active proposal-id)	Check if a proposal’s voting period is still active
(get-proposal-status proposal-id)	Get live status including votes, activeness, and executability
🧠 Workflow Example

Propose a Holiday

(contract-call? .holiday-registry propose-holiday "Peace Day" "A global celebration of unity" "09-21")


Vote

(contract-call? .holiday-registry vote-on-proposal u1 true)


Execute after Voting Ends

(contract-call? .holiday-registry execute-proposal u1)


Query Registered Holiday

(contract-call? .holiday-registry get-holiday u1)

🧾 Error Codes
Code	Meaning
err-owner-only (u100)	Only owner can perform action
err-not-found (u101)	Proposal or holiday not found
err-already-voted (u102)	Voter already voted
err-proposal-not-active (u103)	Proposal not open or already executed
err-insufficient-votes (u104)	Not enough votes to approve
err-already-exists (u105)	Holiday name already exists
err-invalid-input (u106)	Invalid input data
🪙 Deployment Notes

Deploy the contract to the Stacks blockchain using clarinet deploy or stx deploy.

Ensure the proposer and voters use valid principal addresses.

Adjust min-votes-required and voting-period if community size or activity level changes.

💡 Future Enhancements

Add proposal withdrawal or cancellation feature.

Include weighted voting or community tiers.

Add on-chain metadata for cultural region or origin.

Introduce time-based holiday recurrence or celebration counter.

📜 License

This project is released under the MIT License.