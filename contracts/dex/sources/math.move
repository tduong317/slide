/// DEX Math Module - AMM calculations
/// Contains mathematical functions for constant product AMM
module dex::math;

// ===== Constants =====
/// Fee denominator (basis points: 10000 = 100%)
const FEE_DENOMINATOR: u64 = 10000;

// ===== Error Codes =====
const E_ZERO_AMOUNT: u64 = 0;
const E_RESERVES_EMPTY: u64 = 5;

// ===== Square Root Functions =====

/// Calculate square root using binary search
/// Used for initial LP token calculation: LP = sqrt(x * y)
public fun sqrt(x: u64): u64 {
    if (x == 0 || x == 1) {
        return x
    };
    let mut low = 1u64;
    let mut high = x;
    while (low < high) {
        let mid = low + (high - low) / 2;
        if (mid <= x / mid) {
            low = mid + 1;
        } else {
            high = mid;
        }
    };
    low - 1
}

/// Calculate square root for u128 (for large intermediate values)
public fun sqrt_u128(x: u128): u128 {
    if (x == 0 || x == 1) {
        return x
    };
    let mut z = x;
    let mut y = (z + 1) / 2;
    while (y < z) {
        z = y;
        y = (z + x / z) / 2;
    };
    z
}

// ===== Utility Functions =====

/// Return the minimum of two values
public fun min(a: u64, b: u64): u64 {
    if (a < b) { a } else { b }
}

/// Return the maximum of two values
public fun max(a: u64, b: u64): u64 {
    if (a > b) { a } else { b }
}

// ===== AMM Calculation Functions =====

/// Calculate output amount for a swap using constant product formula with fees
///
/// Formula: dy = (dx * (FEE_DENOMINATOR - fee_bps) * y) / (x * FEE_DENOMINATOR + dx * (FEE_DENOMINATOR - fee_bps))
/// For 0.3% fee: dy = (dx * 997 * y) / (x * 1000 + dx * 997)
public fun calculate_swap_output(
    amount_in: u64,
    reserve_in: u64,
    reserve_out: u64,
    fee_bps: u64,
): u64 {
    assert!(amount_in > 0, E_ZERO_AMOUNT);
    assert!(reserve_in > 0 && reserve_out > 0, E_RESERVES_EMPTY);
    assert!(fee_bps < FEE_DENOMINATOR, 1); // fee can't be 100%

    let fee_adjusted = (FEE_DENOMINATOR - fee_bps) as u128;
    let amount_in_u128 = amount_in as u128;
    let reserve_in_u128 = reserve_in as u128;
    let reserve_out_u128 = reserve_out as u128;
    let denominator_u128 = FEE_DENOMINATOR as u128;

    let numerator = amount_in_u128 * fee_adjusted * reserve_out_u128;
    let denominator = reserve_in_u128 * denominator_u128 + amount_in_u128 * fee_adjusted;

    (numerator / denominator) as u64
}

/// Calculate initial LP tokens using geometric mean
/// LP = sqrt(amount_x * amount_y)
public fun calculate_initial_lp(amount_x: u64, amount_y: u64): u64 {
    assert!(amount_x > 0 && amount_y > 0, E_ZERO_AMOUNT);
    let product = (amount_x as u128) * (amount_y as u128);
    sqrt_u128(product) as u64
}

/// Calculate LP tokens for subsequent deposits
/// LP = min(dx/x, dy/y) * total_lp
public fun calculate_subsequent_lp(
    amount_x: u64,
    amount_y: u64,
    reserve_x: u64,
    reserve_y: u64,
    lp_supply: u64,
): u64 {
    assert!(amount_x > 0 && amount_y > 0, E_ZERO_AMOUNT);
    assert!(reserve_x > 0 && reserve_y > 0, E_RESERVES_EMPTY);
    assert!(lp_supply > 0, 2); // assume lp_supply > 0

    let dx_over_x = ((amount_x as u128) * (lp_supply as u128)) / (reserve_x as u128);
    let dy_over_y = ((amount_y as u128) * (lp_supply as u128)) / (reserve_y as u128);

    min(dx_over_x as u64, dy_over_y as u64)
}

/// Calculate token amounts to return when removing liquidity
/// amount_out = (lp_burned / total_lp) * reserve
public fun calculate_remove_liquidity(
    lp_amount: u64,
    lp_supply: u64,
    reserve_x: u64,
    reserve_y: u64,
): (u64, u64) {
    assert!(lp_amount > 0, E_ZERO_AMOUNT);
    assert!(lp_supply > 0, 2);
    assert!(reserve_x > 0 && reserve_y > 0, E_RESERVES_EMPTY);

    let lp_amount_u128 = lp_amount as u128;
    let lp_supply_u128 = lp_supply as u128;
    let reserve_x_u128 = reserve_x as u128;
    let reserve_y_u128 = reserve_y as u128;

    let amount_x_out = (lp_amount_u128 * reserve_x_u128) / lp_supply_u128;
    let amount_y_out = (lp_amount_u128 * reserve_y_u128) / lp_supply_u128;

    (amount_x_out as u64, amount_y_out as u64)
}

/// Get the fee denominator constant
public fun fee_denominator(): u64 {
    FEE_DENOMINATOR
}
