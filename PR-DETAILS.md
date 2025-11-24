# Talent Marketplace Smart Contract Implementation

## Overview
This PR implements a comprehensive smart contract system for the Talent Contract Marketplace, enabling creators to tokenize their future earnings and allow supporters to invest in their long-term success.

## Contract Details

### talent-core.clar (338 lines)
The core contract manages the entire marketplace ecosystem with the following functionality:

#### Key Features
- **Creator Registration**: Creators can register with customizable revenue share percentages
- **Token Investment**: Investors can purchase future earnings tokens with a 1 STX minimum
- **Revenue Distribution**: Automated tracking and distribution of creator income to token holders
- **Claim Mechanism**: Investors can claim their proportional share of distributed revenue
- **Position Tracking**: Complete transparency of investments and returns for all participants
- **Admin Controls**: Emergency pause/unpause functionality for contract security

#### Core Functions

**Public Functions:**
- `register-creator` - Register as a creator with revenue share terms
- `invest-in-creator` - Purchase future earnings tokens from a creator
- `distribute-revenue` - Creator distributes income to token holders
- `claim-revenue` - Investor claims their share of distributed revenue
- `pause-contract` / `unpause-contract` - Admin emergency controls

**Read-Only Functions:**
- `get-creator-info` - Retrieve creator profile and statistics
- `get-creator-id` - Look up creator ID by address
- `get-investor-holding` - View investor's position in a creator
- `get-investor-position` - Get investor's complete portfolio summary
- `get-claimable-revenue` - Calculate unclaimed revenue for an investor
- `get-contract-stats` - Global marketplace statistics
- `get-distribution-info` - Revenue distribution event details
- `is-contract-paused` - Check contract status

#### Data Structures
- **Creators Map**: Stores creator profiles with earnings stats and token issuance
- **Token Holdings**: Tracks investor positions per creator
- **Revenue Distributions**: Records all income distribution events
- **Investor Positions**: Aggregated investment portfolio data

#### Security Features
- Input validation on all public functions
- Access control for admin operations
- Minimum investment requirements
- Safe arithmetic operations
- Emergency pause mechanism
- Protection against duplicate registrations

## Testing
- All contracts pass `clarinet check` validation
- Unit tests run successfully with Vitest
- Contract syntax is clean and valid

## Technical Implementation
- **Language**: Clarity
- **Lines of Code**: 338 lines
- **Error Handling**: 8 custom error codes
- **Data Maps**: 6 storage structures
- **Constants**: Configurable parameters for flexibility

## Use Cases
This marketplace enables:
1. Content creators to fund their work through future revenue shares
2. Artists and musicians to tokenize royalty streams
3. Developers to offer shares in application earnings
4. Athletes to secure training funding via future prize money

## Configuration
- Maximum percentage: 100% (10000 basis points)
- Minimum investment: 1 STX (1,000,000 micro-STX)
- Revenue share: Customizable per creator

## Next Steps
After merge, creators can immediately:
- Register their profiles
- Issue future earnings tokens
- Begin accepting investments
- Distribute revenue to supporters
