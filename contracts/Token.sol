pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  // ERC20 allowance mapping
  mapping(address => mapping(address => uint256)) public allowed;

  // Token holder tracking
  address[] public tokenHolders;
  mapping(address => bool) public isHolder;

  // Dividend tracking
  mapping(address => uint256) public withdrawableDividend;

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return allowed[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    allowed[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    allowed[from][msg.sender] = allowed[from][msg.sender].sub(value);
    _transfer(from, to, value);
    return true;
  }

  // Helper function for transfers with holder tracking
  function _transfer(address from, address to, uint256 value) internal {
    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);
    
    // Update holder list
    _updateHolderStatus(from);
    _updateHolderStatus(to);
  }

  // Helper function to update holder status in the list
  function _updateHolderStatus(address account) internal {
    if (balanceOf[account] == 0) {
      // Remove from holder list if balance is zero
      if (isHolder[account]) {
        isHolder[account] = false;
        // Find and remove from array
        for (uint256 i = 0; i < tokenHolders.length; i++) {
          if (tokenHolders[i] == account) {
            // Swap with last element and pop
            tokenHolders[i] = tokenHolders[tokenHolders.length - 1];
            tokenHolders.pop();
            break;
          }
        }
      }
    } else {
      // Add to holder list if not already there
      if (!isHolder[account]) {
        isHolder[account] = true;
        tokenHolders.push(account);
      }
    }
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0, "Must send ETH to mint");
    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);
    _updateHolderStatus(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    require(amount > 0, "No tokens to burn");
    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);
    _updateHolderStatus(msg.sender);
    dest.transfer(amount);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return tokenHolders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > tokenHolders.length) {
      return address(0);
    }
    return tokenHolders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0, "Must send ETH to record dividend");
    require(totalSupply > 0, "No tokens minted yet");
    
    // Distribute dividend proportionally to current token holders
    for (uint256 i = 0; i < tokenHolders.length; i++) {
      address holder = tokenHolders[i];
      uint256 holderBalance = balanceOf[holder];
      uint256 dividendAmount = msg.value.mul(holderBalance).div(totalSupply);
      withdrawableDividend[holder] = withdrawableDividend[holder].add(dividendAmount);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return withdrawableDividend[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = withdrawableDividend[msg.sender];
    require(amount > 0, "No dividend to withdraw");
    withdrawableDividend[msg.sender] = 0;
    dest.transfer(amount);
  }
}