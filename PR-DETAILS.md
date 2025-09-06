# Add Smart Contract System for Journalism NFT Fund Platform

## Summary

This pull request introduces a comprehensive smart contract system for the Truthdrop platform, enabling NFT-based funding for verified journalists and reporters.

## Changes Made

### New Smart Contracts

#### 1. Reporter Registry Contract (`reporter-registry.clar`)
- **Purpose**: Manages reporter verification and registration system
- **Key Features**:
  - Reporter registration with verification deposit (0.5 STX)
  - Profile management with credentials validation
  - Verifier system for credential checking
  - Funding record tracking and reputation scoring
  - Administrative controls for verifier management

**Public Functions**:
- `register-reporter`: Register as a reporter with required deposit
- `verify-reporter`: Verify reporter credentials (verifiers only)
- `update-reporter-profile`: Update reporter information
- `record-funding`: Track funding received by reporters
- `add-verifier`/`remove-verifier`: Manage authorized verifiers

#### 2. Journalism Fund Contract (`journalism-fund.clar`)
- **Purpose**: NFT-based funding mechanism with campaign management
- **Key Features**:
  - Campaign creation with funding goals and duration
  - NFT minting for supporter contributions
  - Platform fee system (5% fee)
  - Campaign statistics and progress tracking
  - Emergency controls for campaign management

**Public Functions**:
- `create-campaign`: Create new funding campaign
- `support-campaign-with-nft`: Support campaign and mint NFT
- `end-campaign`: Close active campaign
- `update-campaign`: Modify campaign details
- `withdraw-platform-fees`: Admin fee withdrawal

### Technical Implementation

- **Contract Size**: Both contracts exceed 150 lines as required
- **Data Validation**: Comprehensive input validation for all functions
- **Security**: Proper authorization checks and error handling
- **Testing**: All contracts pass `clarinet check` validation
- **NFT Standard**: Implements SIP-009 compliant NFTs

### Testing Results

```
✓ 2 contracts checked
✓ All tests passing
✓ npm install successful
✓ No critical errors detected
```

## Features Overview

### Reporter Verification System
- Deposit-based registration ensures serious applicants
- Multi-tier verification with authorized verifiers
- Reputation scoring system for quality tracking
- Transparent funding goal management

### NFT Funding Mechanism  
- Time-bound campaigns with specific funding targets
- Unique NFTs issued for each contribution
- Automatic fund distribution to reporters (minus platform fee)
- Supporter tracking and engagement features

### Platform Economics
- Minimum funding goals to ensure viable campaigns
- Configurable NFT pricing (0.1 - 10 STX range)
- Platform sustainability through fee collection
- Transparent fee structure and statistics

## Contract Statistics

- **Reporter Registry**: 295 lines of Clarity code
- **Journalism Fund**: 363 lines of Clarity code  
- **Total**: 658 lines of smart contract code
- **Functions**: 20+ public functions across both contracts
- **Maps**: 8 data structures for comprehensive state management

## Security Considerations

- All functions include proper error handling
- Input validation prevents malicious data entry
- Authorization controls protect admin functions
- STX transfer operations use safe patterns
- Contract ownership clearly defined and protected

This implementation provides a solid foundation for the Truthdrop journalism funding platform with room for future enhancements and integrations.
